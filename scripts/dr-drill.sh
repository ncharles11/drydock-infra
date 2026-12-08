#!/usr/bin/env bash
# DR scenario 2, timed orchestration (architecture §9.2, AC-5). SKELETON.
# Destroys and rebuilds the compute stack, so it asks for explicit confirmation.
# Prerequisites (runbook docs/runbooks/dr-restore.md):
#   - the marker-row writer is running (RPO measurement, §8.4),
#   - the manual, timestamped dr/ commit is ready to push (Decision Q-12),
#   - the Let's Encrypt issuer for this run is chosen explicitly (§6.5).
set -euo pipefail

INFRA_DIR="$(cd "$(dirname "$0")/.." && pwd)"
: "${GITOPS_DIR:?export GITOPS_DIR=<local checkout of drydock-gitops>}"
: "${ISSUER:?export ISSUER=letsencrypt-staging|letsencrypt-prod (explicit for every run)}"
REPORT="${INFRA_DIR}/out/dr-drill-$(date -u +%Y%m%d).md"
mkdir -p "$(dirname "$REPORT")"

# Plain variables (T_<name>) keep this portable to macOS bash 3.2.
stamp() { printf -v "T_$1" '%s' "$(date -u +%s)"; printf '%s %s\n' "$(date -u +%H:%M:%S)" "$1" | tee -a "$REPORT"; }

read -r -p "This DESTROYS stacks/compute. Type 'destroy compute' to continue: " ok
[[ "$ok" == "destroy compute" ]] || { echo "aborted"; exit 1; }

echo "# DR drill $(date -u +%F) (issuer: ${ISSUER})" >"$REPORT"

stamp destroy_start
(cd "${INFRA_DIR}/stacks/compute" && tofu destroy -auto-approve)
stamp destroy_end   # RPO = destroy time - max(marker_ts)

stamp dr_commit
# TODO: push the prepared dr/ commit (serverName checklist verified by hand):
#   git -C "$GITOPS_DIR" push

stamp apply_start
# Out of Capacity (R-01): retry by hand with another availability_domain_index.
(cd "${INFRA_DIR}/stacks/compute" && tofu apply -auto-approve)
stamp T0            # RTO clock starts: VMs provisioned (Decision Q-02)

# TODO: remove stale Tailscale devices left by the destroyed nodes (R-12)
# before waiting, so the new nodes keep their canonical hostnames.
stamp tailscale_wait
# TODO: wait until `tailscale status` shows k3s-master, k3s-worker-1, k3s-worker-2 online.

stamp ansible_start
(cd "${INFRA_DIR}/ansible" && ansible-playbook site.yml)
stamp ansible_end

stamp argocd_start
"${INFRA_DIR}/scripts/bootstrap-argocd.sh"
stamp argocd_end

# TODO: poll the public endpoints until they return 200 OK with the latest
# marker row (T_end per app): LedgerCore first, then Lookout and AnomaCheck.
stamp T_end_ledgercore
stamp T_end_all

# shellcheck disable=SC2154 # T_* are assigned dynamically by stamp() via printf -v
{
echo "RTO platform+LedgerCore: $(( (T_T_end_ledgercore - T_T0) / 60 )) min (target < 20)"
echo "RTO all apps:            $(( (T_T_end_all - T_T0) / 60 )) min (target < 30)"
} | tee -a "$REPORT"
echo "Copy ${REPORT} into docs/reports/ and complete RPO, deviations and follow-ups."
