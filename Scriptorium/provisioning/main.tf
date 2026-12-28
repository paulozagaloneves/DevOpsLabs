resource "proxmox_virtual_environment_vm" "scriptorium" {
  name        = var.vm_name
  description = "Scriptorium: interactive labs with accounts (managed by Terraform)"
  vm_id       = var.vm_id
  node_name   = var.node_name
  tags        = sort(var.tags)

  on_boot         = true
  started         = true
  stop_on_destroy = true
  scsi_hardware   = "virtio-scsi-single"

  agent {
    enabled = true
    timeout = "15m" # the agent only starts after cloud-init installs the package
  }

  cpu {
    cores = var.cores
    type  = "host"
  }

  memory {
    dedicated = var.memory_mb
    floating  = 0 # ballooning disabled
  }

  disk {
    datastore_id = var.disk_datastore
    import_from  = proxmox_download_file.debian13.id
    interface    = "scsi0"
    size         = var.disk_gb
    ssd          = true
    discard      = "on"
    iothread     = true
    cache        = var.disk_cache
  }

  initialization {
    datastore_id = var.disk_datastore

    dns {
      domain  = var.dns_domain
      servers = var.dns_servers
    }

    ip_config {
      ipv4 {
        address = "${var.ip}/${var.netmask_cidr}"
        gateway = var.gateway
      }
    }

    user_data_file_id = proxmox_virtual_environment_file.user_data.id
  }

  network_device {
    bridge = var.bridge
    model  = "virtio"
  }

  operating_system {
    type = "l26"
  }

  serial_device {}

  vga {
    type = "serial0"
  }
}
