provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  api_token = var.proxmox_api_token
  insecure  = var.proxmox_insecure

  # SSH access to the node is required to upload the cloud-init snippet
  ssh {
    agent    = true
    username = var.proxmox_ssh_user
  }
}
