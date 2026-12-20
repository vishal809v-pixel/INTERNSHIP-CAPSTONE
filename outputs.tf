output "web_url" {
  value = "http://${google_compute_address.web.address}/"
}

output "db_internal_ip" {
  value = google_compute_instance.db.network_interface[0].network_ip
}

output "backup_bucket" {
  value = google_storage_bucket.backups.name
}
