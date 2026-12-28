locals {
  ssh_public_key = trimspace(
    var.ssh_public_key != "" ? var.ssh_public_key : file(pathexpand(var.ssh_public_key_path))
  )
}

resource "proxmox_virtual_environment_file" "user_data" {
  for_each = var.vms

  node_name    = var.node_name
  datastore_id = var.files_datastore
  content_type = "snippets"

  source_raw {
    file_name = "${each.key}-user-data.yaml"
    data = templatefile("${path.module}/templates/user-data.yaml.tftpl", {
      hostname = each.key
      user     = var.vm_user
      password = var.vm_password
      ssh_key  = local.ssh_public_key
      image    = each.value.image
    })
  }
}
