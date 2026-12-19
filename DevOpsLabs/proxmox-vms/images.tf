resource "proxmox_download_file" "image" {
  for_each = var.images

  node_name           = var.node_name
  datastore_id        = var.files_datastore
  content_type        = "import"
  url                 = each.value.url
  file_name           = each.value.file_name
  overwrite           = false
  overwrite_unmanaged = true
  upload_timeout      = 1800
}
