#!/usr/bin/env bash
# ArgoCD bootstrap (architecture §5.5, §9.2 step 3):
#   1. inject the age private key as the `sops-age` Secret (out of band, never in Git),
#   2. helm install ArgoCD with drydock-gitops/bootstrap/argocd-values.yaml,
#   3. apply the single root Application.
# Runs from the operator workstation over Tailscale (KUBECONFIG -> k3s-master:6443).
set -euo pipefail

: "${KUBECONFIG:=${HOME}/.kube/drydock.yaml}"
: "${SOPS_AGE_KEY_FILE:?export SOPS_AGE_KEY_FILE=<path to the gitops age private key, from the password manager>}"
: "${GITOPS_DIR:?export GITOPS_DIR=<local checkout of drydock-gitops>}"
export KUBECONFIG

ARGOCD_CHART_VERSION="10.18.2" # keep in sync with clusters/prod/infrastructure/argocd.yaml
NS="argocd"

log() { printf '%s %s\n' "$(date -u +%H:%M:%S)" "$*"; }

log "namespace ${NS}"
kubectl create namespace "$NS" --dry-run=client -o yaml | kubectl apply -f -

log "age key Secret (sops-age)"
kubectl -n "$NS" create secret generic sops-age \
  --from-file=keys.txt="$SOPS_AGE_KEY_FILE" \
  --dry-run=client -o yaml | kubectl apply -f -

log "helm install argo-cd ${ARGOCD_CHART_VERSION}"
helm repo add argo https://argoproj.github.io/argo-helm --force-update >/dev/null
helm upgrade --install argocd argo/argo-cd \
  --namespace "$NS" --version "$ARGOCD_CHART_VERSION" \
  --values "${GITOPS_DIR}/bootstrap/argocd-values.yaml" \
  --wait --timeout 10m

log "root Application"
kubectl apply -f "${GITOPS_DIR}/bootstrap/root-app.yaml"
log "done; follow progress with: kubectl -n ${NS} get applications -w"
