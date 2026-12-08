variable "tenancy_ocid" {
  description = "Tenancy OCID (TODO)."
  type        = string
}

variable "compartment_ocid" {
  description = "OCID of the `drydock` compartment (TODO)."
  type        = string
}

variable "region" {
  description = "OCI home region (TODO)."
  type        = string
}

variable "oci_config_profile" {
  description = "Profile in ~/.oci/config, used by the provider and the OCI CLI."
  type        = string
  default     = "DEFAULT"
}

variable "s3_endpoint" {
  description = "Object Storage S3-compatible endpoint (persistent stack output `s3_endpoint`), needed to read its state."
  type        = string
}

variable "state_passphrase" {
  description = "Same passphrase as the persistent stack. Pass via TF_VAR_state_passphrase."
  type        = string
  sensitive   = true
}

variable "availability_domain_index" {
  description = "Index of the availability domain; change it to retry on Out of Capacity (R-01)."
  type        = number
  default     = 0
}

variable "image_ocid" {
  description = "Pinned Canonical Ubuntu 24.04 aarch64 image OCID for the region (TODO: `oci compute image list --operating-system 'Canonical Ubuntu' --operating-system-version 24.04 --shape VM.Standard.A1.Flex`)."
  type        = string
}

variable "ssh_public_key" {
  description = "Operator SSH public key for the `ubuntu` user (used by Ansible over Tailscale only)."
  type        = string
}

variable "tailnet" {
  description = "Tailnet name (TODO), or '-' for the OAuth client's default tailnet."
  type        = string
  default     = "-"
}

variable "tailscale_tag" {
  description = "ACL tag applied to the nodes (must exist in the tailnet policy)."
  type        = string
  default     = "tag:drydock-node"
}
