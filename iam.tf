resource "google_service_account" "web" {
  account_id   = "employee-app"
  display_name = "Employee app (web tier)"
}

resource "google_service_account" "db" {
  account_id   = "employee-db"
  display_name = "Employee database VM"
}

# Both VMs may write logs and metrics (Ops Agent)
resource "google_project_iam_member" "log_writer" {
  for_each = { web = google_service_account.web.email, db = google_service_account.db.email }
  project  = var.project_id
  role     = "roles/logging.logWriter"
  member   = "serviceAccount:${each.value}"
}

resource "google_project_iam_member" "metric_writer" {
  for_each = { web = google_service_account.web.email, db = google_service_account.db.email }
  project  = var.project_id
  role     = "roles/monitoring.metricWriter"
  member   = "serviceAccount:${each.value}"
}

# Secret access: on the single secret only, never project-wide
resource "google_secret_manager_secret_iam_member" "web_reads_secret" {
  secret_id = google_secret_manager_secret.db_password.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.web.email}"
}

resource "google_secret_manager_secret_iam_member" "db_reads_secret" {
  secret_id = google_secret_manager_secret.db_password.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.db.email}"
}

# DB VM may create backup objects in its bucket, nothing else
resource "google_storage_bucket_iam_member" "db_writes_backups" {
  bucket = google_storage_bucket.backups.name
  role   = "roles/storage.objectCreator"
  member = "serviceAccount:${google_service_account.db.email}"
}
