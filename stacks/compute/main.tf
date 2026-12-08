terraform {
  required_version = "~> 1.13.0" # OpenTofu

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "= 9.14.0"
    }
    tailscale = {
      source  = "tailscale/tailscale"
      version = "= 0.30.0"
    }
  }
}

provider "oci" {
  region              = var.region
  tenancy_ocid        = var.tenancy_ocid
  config_file_profile = var.oci_config_profile
}

# OAuth client credentials come from TAILSCALE_OAUTH_CLIENT_ID /
# TAILSCALE_OAUTH_CLIENT_SECRET in the operator shell (SOPS-encrypted at rest).
provider "tailscale" {
  tailnet = var.tailnet
}

# Outputs of the persistent stack (Proposed: terraform_remote_state, §3.1).
data "terraform_remote_state" "persistent" {
  backend = "s3"
  config = {
    bucket                      = "drydock-tfstate"
    key                         = "persistent/terraform.tfstate"
    region                      = var.region
    endpoints                   = { s3 = var.s3_endpoint }
    use_path_style              = true
    skip_region_validation      = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_s3_checksum            = true
  }
}

locals {
  persistent = data.terraform_remote_state.persistent.outputs

  # Node topology, architecture §3.2: 4/4 OCPU, 24/24 GB, 180/200 GB.
  nodes = {
    "k3s-master"   = { ocpus = 2, memory_gbs = 8, ingress = true }
    "k3s-worker-1" = { ocpus = 1, memory_gbs = 8, ingress = false }
    "k3s-worker-2" = { ocpus = 1, memory_gbs = 8, ingress = false }
  }
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = var.tenancy_ocid
}

# Pre-authorized, tagged, reusable, short-lived auth key (Proposed, §3.3).
# Minted on every apply so a DR rebuild never meets an expired key (R-12).
resource "tailscale_tailnet_key" "nodes" {
  reusable      = true
  ephemeral     = false
  preauthorized = true
  expiry        = 3600
  tags          = [var.tailscale_tag]
  description   = "drydock nodes compute stack"
}

resource "oci_core_instance" "node" {
  for_each = local.nodes

  compartment_id      = var.compartment_ocid
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[var.availability_domain_index].name
  display_name        = each.key
  shape               = "VM.Standard.A1.Flex"

  shape_config {
    ocpus         = each.value.ocpus
    memory_in_gbs = each.value.memory_gbs
  }

  source_details {
    source_type             = "image"
    source_id               = var.image_ocid
    boot_volume_size_in_gbs = 60
  }

  create_vnic_details {
    subnet_id      = local.persistent.subnet_id
    hostname_label = each.key
    # The master receives the reserved IP (below), so no ephemeral IP.
    # Workers get an ephemeral public IP for egress only; no inbound rule
    # applies to them (Decision Q-07).
    assign_public_ip = !each.value.ingress
    nsg_ids          = each.value.ingress ? [local.persistent.nsg_ingress_id] : []
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
      hostname           = each.key
      tailscale_auth_key = tailscale_tailnet_key.nodes.key
    }))
  }

  # cloud-init runs only at first boot; a new key must not replace nodes.
  lifecycle {
    ignore_changes = [metadata["user_data"]]
  }
}

# --- Reserved IP attachment to k3s-master (architecture §3.1, §3.2) --------
data "oci_core_vnic_attachments" "master" {
  compartment_id = var.compartment_ocid
  instance_id    = oci_core_instance.node["k3s-master"].id
}

data "oci_core_private_ips" "master" {
  vnic_id = data.oci_core_vnic_attachments.master.vnic_attachments[0].vnic_id
}

# The reserved IP resource is owned by the persistent stack (never destroyed),
# so the assignment is done with the OCI CLI rather than by a second owner of
# the same resource. When the instance is terminated, OCI unassigns the IP.
resource "terraform_data" "reserved_ip_assignment" {
  triggers_replace = [data.oci_core_private_ips.master.private_ips[0].id]

  provisioner "local-exec" {
    command = "oci network public-ip update --profile ${var.oci_config_profile} --public-ip-id ${local.persistent.reserved_ip_id} --private-ip-id ${data.oci_core_private_ips.master.private_ips[0].id} --wait-for-state ASSIGNED"
  }
}
