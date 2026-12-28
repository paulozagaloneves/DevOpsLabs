locals {
  ssh_public_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
}

resource "proxmox_virtual_environment_file" "user_data" {
  node_name    = var.node_name
  datastore_id = var.files_datastore
  content_type = "snippets"

  source_raw {
    file_name = "${var.vm_name}-user-data.yaml"
    data = templatefile("${path.module}/templates/user-data.yaml.tftpl", {
      hostname = var.vm_name
      fqdn     = "${var.vm_name}.${var.dns_domain}"
      user     = var.vm_user
      password = var.vm_password
      ssh_key  = local.ssh_public_key
    })
  }
}
