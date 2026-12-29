resource "proxmox_download_file" "debian13" {
  node_name           = var.node_name
  datastore_id        = var.files_datastore
  content_type        = "import"
  url                 = var.image_url
  file_name           = var.image_file_name
  overwrite           = false
  overwrite_unmanaged = true
  upload_timeout      = 1800
}
