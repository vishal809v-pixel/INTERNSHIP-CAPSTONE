# Only the secret container is managed here. The password VALUE is added by hand
# (see README) so it never appears in Terraform code or state.
resource "google_secret_manager_secret" "db_password" {
  secret_id = "db-password"

  replication {
    auto {}
  }

  depends_on = [google_project_service.apis]
}
