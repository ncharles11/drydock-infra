# Three Object Storage buckets, each with its own IAM user, group, policy and
# Customer Secret Key (Decision Q-10, architecture §3.1 "Bucket isolation").

locals {
  buckets = {
    "drydock-tfstate"           = { user = "drydock-tofu", purpose = "OpenTofu state, one key per stack" }
    "drydock-backup-ledgercore" = { user = "drydock-cnpg-ledgercore", purpose = "LedgerCore base backups + WAL" }
    "drydock-backup-lookout"    = { user = "drydock-cnpg-lookout", purpose = "Lookout base backups + WAL" }
  }
}

resource "oci_objectstorage_bucket" "this" {
  for_each = local.buckets

  compartment_id = var.compartment_ocid
  namespace      = data.oci_objectstorage_namespace.this.namespace
  name           = each.key
  access_type    = "NoPublicAccess"
  storage_tier   = "Standard"

  # Proposed: never destroyed, even by mistake.
  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_user" "bucket" {
  for_each = local.buckets

  compartment_id = var.tenancy_ocid
  name           = each.value.user
  description    = "S3 access to ${each.key} only (${each.value.purpose})"
  # Identity-domain tenancies require a primary e-mail on every user. Plus
  # addressing gives each service user a distinct address in the same mailbox.
  email = "${split("@", var.service_user_email)[0]}+${each.value.user}@${split("@", var.service_user_email)[1]}"
}

resource "oci_identity_group" "bucket" {
  for_each = local.buckets

  compartment_id = var.tenancy_ocid
  name           = "${each.value.user}-group"
  description    = "Members may manage objects in ${each.key} only"
}

resource "oci_identity_user_group_membership" "bucket" {
  for_each = local.buckets

  user_id  = oci_identity_user.bucket[each.key].id
  group_id = oci_identity_group.bucket[each.key].id
}

resource "oci_identity_policy" "bucket" {
  for_each = local.buckets

  compartment_id = var.tenancy_ocid
  name           = "${each.value.user}-policy"
  description    = "Least privilege on ${each.key} (Decision Q-10)"
  statements = [
    "Allow group ${oci_identity_group.bucket[each.key].name} to read buckets in compartment ${var.compartment_name} where target.bucket.name = '${each.key}'",
    "Allow group ${oci_identity_group.bucket[each.key].name} to manage objects in compartment ${var.compartment_name} where target.bucket.name = '${each.key}'",
  ]
}

# The secret is returned only once, at creation. It then lives in the
# (encrypted) state. Proposed: copy the CNPG keys into drydock-gitops as
# SOPS-encrypted Secrets, and the drydock-tofu key into the operator's
# password manager.
resource "oci_identity_customer_secret_key" "bucket" {
  for_each = local.buckets

  user_id      = oci_identity_user.bucket[each.key].id
  display_name = "${each.value.user}-s3"
}
