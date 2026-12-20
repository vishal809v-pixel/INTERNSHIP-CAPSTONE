resource "google_compute_network" "vpc" {
  name                    = "employee-vpc"
  auto_create_subnetworks = false
  depends_on              = [google_project_service.apis]
}

resource "google_compute_subnetwork" "web" {
  name          = "web-subnet"
  network       = google_compute_network.vpc.id
  region        = var.region
  ip_cidr_range = "10.0.1.0/24"
}

resource "google_compute_subnetwork" "db" {
  name                     = "db-subnet"
  network                  = google_compute_network.vpc.id
  region                   = var.region
  ip_cidr_range            = "10.0.2.0/24"
  private_ip_google_access = true
}

# Outbound-only internet for the private database subnet (package installs, Ops Agent)
resource "google_compute_router" "router" {
  name    = "employee-router"
  network = google_compute_network.vpc.id
  region  = var.region
}

resource "google_compute_router_nat" "nat" {
  name                               = "employee-nat"
  router                             = google_compute_router.router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.db.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }
}

# --- Firewall ---
resource "google_compute_firewall" "web_http" {
  name          = "allow-web-http-https"
  network       = google_compute_network.vpc.name
  direction     = "INGRESS"
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["web"]

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }
}

resource "google_compute_firewall" "web_to_db" {
  name        = "allow-web-to-db"
  network     = google_compute_network.vpc.name
  direction   = "INGRESS"
  source_tags = ["web"]
  target_tags = ["db"]

  allow {
    protocol = "tcp"
    ports    = ["3306"]
  }
}

resource "google_compute_firewall" "iap_ssh" {
  name          = "allow-iap-ssh"
  network       = google_compute_network.vpc.name
  direction     = "INGRESS"
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["web", "db"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}
