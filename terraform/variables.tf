variable "prefix" {
  description = "Short name prefix for all resources (lowercase, no spaces)."
  type        = string
  default     = "silas-k8s"
}

variable "location" {
  description = "Azure region. Keep it close to you for latency and cost."
  type        = string
  default     = "southafricanorth"
}

variable "admin_username" {
  description = "Linux admin user for the VMs."
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key_path" {
  description = "Path to your SSH public key."
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "allowed_ssh_cidr" {
  description = "Your public IP in CIDR form, e.g. 41.13.10.20/32. Find it with: curl ifconfig.me. This locks SSH and the API to you only."
  type        = string
  # No default on purpose: you must set this.
}

variable "worker_count" {
  description = "Number of worker nodes (the control plane is always one)."
  type        = number
  default     = 2
}

variable "vm_size" {
  description = "VM size for all three nodes. B2s (2 vCPU / 4 GB) is the minimum comfortable lab size."
  type        = string
  default     = "Standard_B2s"
}

variable "k8s_version" {
  description = "Kubernetes minor version for the pkgs.k8s.io apt repo. Verify against https://kubernetes.io/releases/ and the current CKA curriculum before building."
  type        = string
  default     = "1.33"
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default = {
    project = "k8s-homelab"
    owner   = "silas"
    purpose = "cka-lab"
  }
}
