resource "proxmox_virtual_environment_vm" "vm" {
  for_each = var.vms

  name      = each.key
  vm_id     = each.value.vm_id
  node_name = var.node_name
  tags      = sort(each.value.tags)

  on_boot         = true
  started         = true
  stop_on_destroy = true
  scsi_hardware   = "virtio-scsi-single"

  agent {
    enabled = true
    timeout = "15m" # o agente so arranca depois do cloud-init instalar o pacote
  }

  cpu {
    cores = each.value.cores
    type  = "host"
  }

  memory {
    dedicated = each.value.memory_mb
  }

  disk {
    datastore_id = var.disk_datastore
    import_from  = proxmox_download_file.image[each.value.image].id
    interface    = "scsi0"
    size         = each.value.disk_gb
    ssd          = true
    discard      = "on"
    iothread     = true
  }

  initialization {
    datastore_id = var.disk_datastore

    dns {
      servers = var.dns_servers
    }

    ip_config {
      ipv4 {
        address = "${each.value.ip}/${var.netmask_cidr}"
        gateway = var.gateway
      }
    }

    user_data_file_id = proxmox_virtual_environment_file.user_data[each.key].id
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
