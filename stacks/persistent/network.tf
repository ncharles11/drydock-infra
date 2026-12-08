# VCN, Internet Gateway, route table, public subnet, Security List and the
# ingress NSG (architecture §3.1 "Security list rules").
# Proposed implementation: the subnet Security List carries only VCN-internal
# and egress rules; public 80/443 lives in nsg-ingress, attached to the
# k3s-master VNIC only (by the compute stack).

resource "oci_core_vcn" "drydock" {
  compartment_id = var.compartment_ocid
  display_name   = "drydock-vcn"
  cidr_blocks    = [var.vcn_cidr]
  dns_label      = "drydock"
}

resource "oci_core_internet_gateway" "igw" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.drydock.id
  display_name   = "drydock-igw"
  enabled        = true
}

resource "oci_core_route_table" "public" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.drydock.id
  display_name   = "drydock-public-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.igw.id
  }
}

resource "oci_core_security_list" "nodes" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.drydock.id
  display_name   = "drydock-nodes"

  # Egress: package installs, image pulls, Tailscale, ACME, Object Storage, Discord.
  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "all"
    description = "All egress"
  }

  # k3s node-to-node traffic from the VCN only (Proposed narrow set:
  # API 6443, kubelet 10250, flannel VXLAN 8472/udp, node-exporter 9100).
  ingress_security_rules {
    source      = var.vcn_cidr
    protocol    = "6"
    description = "k3s API (VCN only)"
    tcp_options {
      min = 6443
      max = 6443
    }
  }

  ingress_security_rules {
    source      = var.vcn_cidr
    protocol    = "6"
    description = "kubelet (VCN only)"
    tcp_options {
      min = 10250
      max = 10250
    }
  }

  # node-exporter runs on the host network: vmagent reaches the other nodes'
  # exporters through their VCN address (Phase 4).
  ingress_security_rules {
    source      = var.vcn_cidr
    protocol    = "6"
    description = "node-exporter (VCN only)"
    tcp_options {
      min = 9100
      max = 9100
    }
  }

  ingress_security_rules {
    source      = var.vcn_cidr
    protocol    = "17"
    description = "flannel VXLAN (VCN only)"
    udp_options {
      min = 8472
      max = 8472
    }
  }

  # Deliberately absent: any rule for TCP 22 or 6443 from 0.0.0.0/0 (spec §3.2),
  # any inbound Internet rule for the workers (Decision Q-07), and UDP 41641
  # for Tailscale (Proposed: NAT traversal + DERP need no inbound rule).
}

resource "oci_core_subnet" "public" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.drydock.id
  display_name               = "drydock-public"
  cidr_block                 = var.subnet_cidr
  dns_label                  = "nodes"
  route_table_id             = oci_core_route_table.public.id
  security_list_ids          = [oci_core_security_list.nodes.id]
  prohibit_public_ip_on_vnic = false
}

resource "oci_core_network_security_group" "ingress" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.drydock.id
  display_name   = "nsg-ingress"
}

resource "oci_core_network_security_group_security_rule" "ingress_tcp" {
  for_each = toset(["80", "443"])

  network_security_group_id = oci_core_network_security_group.ingress.id
  direction                 = "INGRESS"
  protocol                  = "6"
  source                    = "0.0.0.0/0"
  source_type               = "CIDR_BLOCK"
  description               = "Public HTTP(S) to Traefik on k3s-master (ACME HTTP-01 needs 80)"

  tcp_options {
    destination_port_range {
      min = tonumber(each.value)
      max = tonumber(each.value)
    }
  }
}

# Reserved public IP: never destroyed, so DNS never changes (architecture §1.2).
# The compute stack assigns it to the k3s-master private IP; that assignment
# is therefore ignored here.
resource "oci_core_public_ip" "ingress" {
  compartment_id = var.compartment_ocid
  display_name   = "drydock-ingress"
  lifetime       = "RESERVED"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [private_ip_id]
  }
}
