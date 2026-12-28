# --- Proxmox ---------------------------------------------------------------
variable "proxmox_endpoint" {
  description = "URL da API do Proxmox"
  type        = string
  default     = "https://192.168.1.199:8006/"
}

variable "proxmox_api_token" {
  description = "API token no formato user@realm!tokenid=secret"
  type        = string
  sensitive   = true
}

variable "proxmox_insecure" {
  description = "Aceitar certificado self-signed"
  type        = bool
  default     = true
}

variable "proxmox_ssh_user" {
  description = "Utilizador SSH no node (upload de snippets)"
  type        = string
  default     = "root"
}

variable "node_name" {
  type    = string
  default = "defiant"
}

variable "disk_datastore" {
  description = "Storage dos discos das VMs"
  type        = string
  default     = "local-lvm"
}

variable "files_datastore" {
  description = "Storage das imagens (import) e snippets"
  type        = string
  default     = "local"
}

# --- Rede ------------------------------------------------------------------
variable "bridge" {
  type    = string
  default = "vmbr0"
}

variable "gateway" {
  type    = string
  default = "192.168.1.1"
}

variable "netmask_cidr" {
  type    = number
  default = 24
}

variable "dns_servers" {
  type    = list(string)
  default = ["192.168.1.53"]
}

# --- Acesso as VMs ---------------------------------------------------------
variable "vm_user" {
  type    = string
  default = "paulo"
}

variable "vm_password" {
  type      = string
  sensitive = true
}

variable "ssh_public_key" {
  description = "Public key content; takes precedence over ssh_public_key_path (use it where the file does not exist, e.g. Semaphore)"
  type        = string
  default     = ""
}

variable "ssh_public_key_path" {
  description = "Public key file, used when ssh_public_key is empty"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

# --- Imagens ---------------------------------------------------------------
variable "images" {
  description = "Imagens cloud (chave => url + nome do ficheiro no Proxmox)"
  type = map(object({
    url       = string
    file_name = string
  }))
  default = {
    debian13 = {
      url       = "https://cloud.debian.org/images/cloud/trixie/latest/debian-13-genericcloud-amd64.qcow2"
      file_name = "debian-13-genericcloud-amd64.qcow2"
    }
    debian14 = {
      url       = "https://cloud.debian.org/images/cloud/forky/daily/latest/debian-14-genericcloud-amd64-daily.qcow2"
      file_name = "debian-14-genericcloud-amd64-daily.qcow2"
    }
    fedora45 = {
      url       = "https://download.fedoraproject.org/pub/fedora/linux/releases/45/Cloud/x86_64/images/Fedora-Cloud-Base-Generic-45-1.4.x86_64.qcow2"
      file_name = "Fedora-Cloud-Base-Generic-45-1.4.x86_64.qcow2"
    }
  }
}

# --- VMs -------------------------------------------------------------------
variable "vms" {
  type = map(object({
    vm_id     = number
    ip        = string
    image     = string
    tags      = list(string)
    cores     = optional(number, 2)
    memory_mb = optional(number, 4096)
    disk_gb   = optional(number, 25)
  }))
  default = {
    "debian-13-devops" = {
      vm_id = 100
      ip    = "192.168.1.210"
      image = "debian13"
      tags  = ["devops", "labs", "debian"]
    }
    "debian-14-devops" = {
      vm_id = 101
      ip    = "192.168.1.211"
      image = "debian14"
      tags  = ["devops", "labs", "debian"]
    }
    "fedora-45-devops" = {
      vm_id = 102
      ip    = "192.168.1.212"
      image = "fedora45"
      tags  = ["devops", "labs", "fedora"]
    }
  }
}
