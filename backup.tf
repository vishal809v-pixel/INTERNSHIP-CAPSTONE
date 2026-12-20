# 1) Daily disk snapshots of the database data disk, kept 7 days
resource "google_compute_resource_policy" "daily_snapshot" {
  name   = "db-daily-snapshot"
  region = var.region

  snapshot_schedule_policy {
    schedule {
      daily_schedule {
        days_in_cycle = 1
        start_time    = "20:00" # UTC = 01:30 IST
      }
    }
    retention_policy {
      max_retention_days    = 7
      on_source_disk_delete = "KEEP_AUTO_SNAPSHOTS"
    }
  }
}

resource "google_compute_disk_resource_policy_attachment" "db_snapshots" {
  name = google_compute_resource_policy.daily_snapshot.name
  disk = google_compute_disk.db_data.name
  zone = var.zone
}

# 2) Nightly logical dumps (mysqldump) copied to a private bucket, kept 30 days
resource "google_storage_bucket" "backups" {
  name                        = "${var.project_id}-employee-db-backups"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      age = 30
    }
    action {
      type = "Delete"
    }
  }
}
