variable "tenancy_ocid" {
  description = "Tenancy OCID (TODO in terraform.tfvars)."
  type        = string
}

variable "compartment_ocid" {
  description = "OCID of the `drydock` compartment (TODO in terraform.tfvars)."
  type        = string
}

variable "compartment_name" {
  description = "Name of the compartment, used in IAM policy statements."
  type        = string
  default     = "drydock"
}

variable "region" {
  description = "OCI home region, e.g. eu-frankfurt-1 (TODO)."
  type        = string
}

variable "oci_config_profile" {
  description = "Profile in ~/.oci/config used by the provider."
  type        = string
  default     = "DEFAULT"
}

variable "state_passphrase" {
  description = "Passphrase for OpenTofu state encryption (min 16 chars). Pass via TF_VAR_state_passphrase, never in a file."
  type        = string
  sensitive   = true
}

variable "vcn_cidr" {
  description = "VCN CIDR."
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_cidr" {
  description = "Public subnet CIDR for the three nodes."
  type        = string
  default     = "10.0.1.0/24"
}

variable "budget_amount" {
  description = "Monthly budget in the tenancy currency (spec §2.1: EUR 1)."
  type        = number
  default     = 1
}

variable "budget_alert_email" {
  description = "Recipient(s) of the budget alert, comma separated (TODO)."
  type        = string
}

variable "service_user_email" {
  description = "Mailbox for the IAM service users' mandatory primary e-mail; each user gets a +<user> alias (TODO)."
  type        = string
}
