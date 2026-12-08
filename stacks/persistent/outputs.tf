# Read by the compute stack through terraform_remote_state (Proposed, §3.1).

output "subnet_id" {
  value = oci_core_subnet.public.id
}

output "nsg_ingress_id" {
  value = oci_core_network_security_group.ingress.id
}

output "reserved_ip_id" {
  value = oci_core_public_ip.ingress.id
}

output "reserved_ip_address" {
  description = "Point the application DNS A records here."
  value       = oci_core_public_ip.ingress.ip_address
}

output "vcn_cidr" {
  value = var.vcn_cidr
}

output "objectstorage_namespace" {
  value = data.oci_objectstorage_namespace.this.namespace
}

output "s3_endpoint" {
  description = "endpointURL for CNPG ObjectStore resources and the s3 backend."
  value       = "https://${data.oci_objectstorage_namespace.this.namespace}.compat.objectstorage.${var.region}.oraclecloud.com"
}

output "bucket_names" {
  value = keys(oci_objectstorage_bucket.this)
}

output "s3_access_key_ids" {
  description = "Customer Secret Key access key IDs, per bucket."
  value       = { for b, k in oci_identity_customer_secret_key.bucket : b => k.id }
}

output "s3_secret_keys" {
  description = "Read once with `tofu output -json s3_secret_keys`, then SOPS-encrypt. Never commit in clear."
  value       = { for b, k in oci_identity_customer_secret_key.bucket : b => k.key }
  sensitive   = true
}
