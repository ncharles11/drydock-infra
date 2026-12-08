#!/usr/bin/env bash
# AC-2 (architecture §12): run from a host OUTSIDE the tailnet.
# Expected: only 80/443 open on the reserved IP; nothing open on the workers;
# 22, 6443, ArgoCD and Grafana filtered or unreachable.
set -euo pipefail

: "${RESERVED_IP:?export RESERVED_IP=<persistent stack output reserved_ip_address>}"
WORKER_IPS="${WORKER_IPS:-}"   # compute stack output worker_ephemeral_ips, space separated
fail=0

check_host() {
  local host=$1 allowed=$2 open
  open=$(nmap -Pn -p- --open -oG - "$host" | grep -oE '[0-9]+/open' | cut -d/ -f1 | sort -n | tr '\n' ' ' | sed 's/ $//')
  echo "$host open ports: [${open}] (allowed: [${allowed}])"
  if [[ "$open" != "$allowed" ]]; then
    echo "FAIL: unexpected exposure on $host"; fail=1
  fi
}

check_host "$RESERVED_IP" "80 443"
for w in $WORKER_IPS; do check_host "$w" ""; done

# ArgoCD and Grafana must have no public route (ClusterIP only, §5.2).
for host in ${ADMIN_HOSTNAMES:-}; do
  code=$(curl -sk -o /dev/null -w '%{http_code}' --resolve "${host}:443:${RESERVED_IP}" "https://${host}/" || true)
  echo "https://${host}/ -> ${code}"
  [[ "$code" == "404" || "$code" == "000" ]] || { echo "FAIL: ${host} answers publicly"; fail=1; }
done

exit "$fail"
