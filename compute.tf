resource "google_compute_address" "web" {
  name   = "web-static-ip"
  region = var.region
}

resource "google_compute_instance" "web" {
  name         = "web-vm"
  machine_type = var.machine_type
  zone         = var.zone
  tags         = ["web"]

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.web.id
    access_config {
      nat_ip = google_compute_address.web.address
    }
  }

  service_account {
    email  = google_service_account.web.email
    scopes = ["cloud-platform"]
  }

  metadata = {
    startup-script         = file("${path.module}/scripts/web-startup.sh")
    block-project-ssh-keys = "true"
  }
}

resource "google_compute_disk" "db_data" {
  name = "db-data-disk"
  type = "pd-balanced"
  zone = var.zone
  size = var.db_disk_size_gb
}

resource "google_compute_instance" "db" {
  name         = "db-vm"
  machine_type = var.machine_type
  zone         = var.zone
  tags         = ["db"]

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 10
    }
  }

  attached_disk {
    source      = google_compute_disk.db_data.id
    device_name = "data"
  }

  # No access_config block = no external IP
  network_interface {
    subnetwork = google_compute_subnetwork.db.id
  }

  service_account {
    email  = google_service_account.db.email
    scopes = ["cloud-platform"]
  }

  metadata = {
    startup-script         = file("${path.module}/scripts/db-startup.sh")
    backup-bucket          = google_storage_bucket.backups.name
    block-project-ssh-keys = "true"
  }

  depends_on = [google_compute_router_nat.nat]
}
