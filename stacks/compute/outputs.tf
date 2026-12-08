output "private_ips" {
  description = "VCN private IP per node (k3s --node-ip)."
  value       = { for n, i in oci_core_instance.node : n => i.private_ip }
}

output "worker_ephemeral_ips" {
  description = "Scan these too in tests/external-scan.sh (Proposed, AC-2)."
  value       = { for n, i in oci_core_instance.node : n => i.public_ip if n != "k3s-master" }
}

output "tailscale_hostnames" {
  description = "Ansible inventory names (MagicDNS)."
  value       = keys(local.nodes)
}
