# drydock-infra

OpenTofu (two stacks) and Ansible for the Drydock k3s platform on OCI Always Free.
See `docs/architecture.md` §3, §4 and §15.1 in the documentation repository.

| Path | Content |
| :-- | :-- |
| `stacks/persistent/` | Never destroyed: 3 buckets with one IAM user, group, policy and Customer Secret Key each; reserved IP; VCN, IGW, subnet, Security List, `nsg-ingress`; EUR 1 budget alert |
| `stacks/compute/` | Destroyed in DR: 3 A1 instances, cloud-init (Tailscale), reserved IP on `k3s-master` |
| `ansible/` | `hardening`, `host_firewall`, `k3s_server`, `k3s_agent`, run over Tailscale |
| `scripts/` | `preflight-quota.sh`, `bootstrap-argocd.sh`, `dr-drill.sh` |
| `tests/` | `external-scan.sh` (AC-2) |
| `docs/runbooks/` | Pointers to the DR runbooks (in the documentation repository) and infra-only procedures |

## Architecture

The platform diagram (Internet, GitHub, Tailscale, OCI VCN and k3s cluster, Object Storage, and the CI/CD and GitOps flows) and the deployment sequence are in the [drydock-gitops README](https://github.com/ncharles11/drydock-gitops#architecture). This repository provides the layer below: the OCI resources, the nodes, and the k3s installation that the GitOps repository runs on.

## Prerequisites

OpenTofu 1.13.x, OCI CLI, Ansible core with `ansible-galaxy collection install -r ansible/requirements.yml`,
SOPS + age, Helm, kubectl, Tailscale on the operator workstation.

## First run

```bash
export TF_VAR_state_passphrase='<from password manager, 16+ chars>'
cp stacks/backend.s3.tfbackend.example stacks/backend.s3.tfbackend   # fill TODOs
cp stacks/persistent/terraform.tfvars.example stacks/persistent/terraform.tfvars

# 1. Persistent stack, first time with local state (it creates drydock-tfstate)
cd stacks/persistent
mv backend.tf backend.tf.off && tofu init && tofu apply
mv backend.tf.off backend.tf
export AWS_ACCESS_KEY_ID=... AWS_SECRET_ACCESS_KEY=...   # drydock-tofu key (tofu output)
tofu init -migrate-state -backend-config=../backend.s3.tfbackend

# 2. Compute stack
cd ../compute && cp terraform.tfvars.example terraform.tfvars
export TAILSCALE_OAUTH_CLIENT_ID=... TAILSCALE_OAUTH_CLIENT_SECRET=...
tofu init -backend-config=../backend.s3.tfbackend && tofu apply

# 3. Nodes
cd ../../ansible && ansible-playbook site.yml   # twice: the second run must show changed=0

# 4. GitOps
# (still in ansible/; drydock-gitops is cloned next to drydock-infra)
KUBECONFIG=~/.kube/drydock.yaml GITOPS_DIR=../../drydock-gitops SOPS_AGE_KEY_FILE=<path-to-gitops-age-key> ../scripts/bootstrap-argocd.sh
```

`tofu destroy` is only ever run on `stacks/compute/`.

## License

MIT. See [LICENSE](LICENSE).
