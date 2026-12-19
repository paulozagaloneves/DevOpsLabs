provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  api_token = var.proxmox_api_token
  insecure  = var.proxmox_insecure

  # SSH ao node e necessario para enviar os snippets de cloud-init
  ssh {
    agent    = true
    username = var.proxmox_ssh_user
  }
}
