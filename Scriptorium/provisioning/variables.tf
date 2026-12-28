# --- Proxmox ---------------------------------------------------------------
variable "proxmox_endpoint" {
  description = "Proxmox API URL"
  type        = string
  default     = "https://192.168.1.198:8006/"
}

variable "proxmox_api_token" {
  description = "API token in the format user@realm!tokenid=secret"
  type        = string
  sensitive   = true
}

variable "proxmox_insecure" {
  description = "Accept the self-signed certificate"
  type        = bool
  default     = true
}

variable "proxmox_ssh_user" {
  description = "SSH user on the node (snippet upload)"
  type        = string
  default     = "root"
}

variable "node_name" {
  description = "Proxmox node name"
  type        = string
  default     = "reliant"
}

variable "disk_datastore" {
  description = "Datastore for the VM disks"
  type        = string
  default     = "local-lvm"
}

variable "disk_cache" {
  description = "Disk cache mode (writeback: reliant runs LVM-thin on mdadm RAID1)"
  type        = string
  default     = "writeback"
}

variable "files_datastore" {
  description = "Datastore for the cloud image (import) and snippets"
  type        = string
  default     = "local"
}

# --- Image -----------------------------------------------------------------
variable "image_url" {
  description = "Debian 13 (trixie) GenericCloud image"
  type        = string
  default     = "https://cloud.debian.org/images/cloud/trixie/latest/debian-13-genericcloud-amd64.qcow2"
}

variable "image_file_name" {
  description = "File name on Proxmox (distinct from other projects so states do not collide)"
  type        = string
  default     = "scriptorium-debian-13-genericcloud-amd64.qcow2"
}

# --- VM --------------------------------------------------------------------
variable "vm_name" {
  type    = string
  default = "scriptorium"
}

variable "vm_id" {
  type    = number
  default = 151
}

variable "tags" {
  type    = list(string)
  default = ["scriptorium", "docker", "debian"]
}

variable "cores" {
  type    = number
  default = 2
}

variable "memory_mb" {
  type    = number
  default = 4096
}

variable "disk_gb" {
  type    = number
  default = 40
}

# --- Network ---------------------------------------------------------------
variable "bridge" {
  type    = string
  default = "vmbr0"
}

variable "ip" {
  type    = string
  default = "192.168.1.51"
}

variable "netmask_cidr" {
  type    = number
  default = 24
}

variable "gateway" {
  type    = string
  default = "192.168.1.1"
}

variable "dns_servers" {
  type    = list(string)
  default = ["192.168.1.53", "1.1.1.1"]
}

variable "dns_domain" {
  description = "Search domain"
  type        = string
  default     = "kode.expert"
}

# --- VM access -------------------------------------------------------------
variable "vm_user" {
  type    = string
  default = "paulo"
}

variable "vm_password" {
  type      = string
  sensitive = true
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/id_ed25519.pub"
}
