output "resource_group" {
  description = "Resource group holding the lab."
  value       = azurerm_resource_group.rg.name
}

output "control_plane_public_ip" {
  description = "Public IP of the control-plane node."
  value       = azurerm_public_ip.node[0].ip_address
}

output "worker_public_ips" {
  description = "Public IPs of the worker nodes."
  value       = [for i in range(1, local.node_count) : azurerm_public_ip.node[i].ip_address]
}

output "ssh_control_plane" {
  description = "Ready-to-paste SSH command for the control plane."
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.node[0].ip_address}"
}

output "ssh_workers" {
  description = "Ready-to-paste SSH commands for the workers."
  value       = [for i in range(1, local.node_count) : "ssh ${var.admin_username}@${azurerm_public_ip.node[i].ip_address}"]
}

output "next_steps" {
  description = "What to do after terraform apply."
  value = join("\n", [
    "1. Copy scripts up:  scp -r scripts ${var.admin_username}@${azurerm_public_ip.node[0].ip_address}:~/",
    "2. SSH to the control plane:  ssh ${var.admin_username}@${azurerm_public_ip.node[0].ip_address}",
    "3. On the control plane:  sudo bash scripts/kubeadm-init.sh   (copy the join command it prints)",
    "4. On each worker:  sudo <the join command>   (or: sudo bash scripts/join-worker.sh \"<join command>\")",
    "5. Back on the control plane:  kubectl get nodes -w",
    "6. Capture proof in docs/proof/, then:  cd terraform && terraform destroy",
  ])
}
