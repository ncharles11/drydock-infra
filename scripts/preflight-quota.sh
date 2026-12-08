#!/usr/bin/env bash
# Account pre-flight (architecture §3.0, Proposed): capture the Always Free
# quotas before Phase 1 and before every DR drill. The spec still requires the
# check in the OCI console; this script records the same figures as text.
# Read-only: it only calls `oci limits` list/get commands.
set -euo pipefail

: "${OCI_TENANCY_OCID:?export OCI_TENANCY_OCID (TODO)}"
: "${OCI_AD:?export OCI_AD, e.g. 'xxxx:EU-FRANKFURT-1-AD-1' (TODO)}"
PROFILE="${OCI_CLI_PROFILE:-DEFAULT}"

echo "== Compute: A1 OCPU and memory (expect 4 OCPU, 24 GB)"
for limit in standard-a1-core-count standard-a1-memory-count; do
  oci --profile "$PROFILE" limits resource-availability get \
    --compartment-id "$OCI_TENANCY_OCID" --service-name compute \
    --limit-name "$limit" --availability-domain "$OCI_AD" \
    --query 'data.{available:available,used:used}' --output table
done

echo "== Block storage (expect 200 GB total)"
oci --profile "$PROFILE" limits value list --compartment-id "$OCI_TENANCY_OCID" \
  --service-name block-storage --output table

echo "== Object Storage (expect 20 GB and 50,000 API requests/month, tenancy-wide)"
oci --profile "$PROFILE" limits value list --compartment-id "$OCI_TENANCY_OCID" \
  --service-name object-storage --output table

echo "Reminder: PAYG account and the EUR 1 budget alert must be in place (spec §2.1)."
