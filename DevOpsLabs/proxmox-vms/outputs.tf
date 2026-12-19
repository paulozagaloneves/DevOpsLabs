output "vms" {
  description = "VMs criadas"
  value = {
    for name, vm in proxmox_virtual_environment_vm.vm : name => {
      vm_id = vm.vm_id
      ip    = var.vms[name].ip
      ssh   = "ssh ${var.vm_user}@${var.vms[name].ip}"
    }
  }
}
