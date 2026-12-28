output "vm" {
  description = "Created VM"
  value = {
    name  = proxmox_virtual_environment_vm.scriptorium.name
    vm_id = proxmox_virtual_environment_vm.scriptorium.vm_id
    ip    = var.ip
    ssh   = "ssh ${var.vm_user}@${var.ip}"
  }
}
