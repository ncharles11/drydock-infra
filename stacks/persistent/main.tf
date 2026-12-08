terraform {
  required_version = "~> 1.13.0" # OpenTofu

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "= 9.14.0"
    }
  }
}

provider "oci" {
  region              = var.region
  tenancy_ocid        = var.tenancy_ocid
  config_file_profile = var.oci_config_profile
}

data "oci_objectstorage_namespace" "this" {
  compartment_id = var.tenancy_ocid
}

# ---------------------------------------------------------------------------
# Account pre-flight: EUR 1 budget alert (architecture §3.0, Proposed: in Git).
# PAYG upgrade and the quota check stay manual (see scripts/preflight-quota.sh).
# ---------------------------------------------------------------------------
resource "oci_budget_budget" "drydock" {
  compartment_id = var.tenancy_ocid
  display_name   = "drydock-budget"
  description    = "Always Free guard: alert on any spend"
  amount         = var.budget_amount
  reset_period   = "MONTHLY"
  target_type    = "COMPARTMENT"
  targets        = [var.compartment_ocid]
}

resource "oci_budget_alert_rule" "any_spend" {
  budget_id      = oci_budget_budget.drydock.id
  display_name   = "drydock-actual-spend"
  type           = "ACTUAL"
  threshold      = 100
  threshold_type = "PERCENTAGE"
  recipients     = var.budget_alert_email
  message        = "Drydock spend reached the budget (Always Free limits exceeded?)"
}
