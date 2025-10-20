# The VPC network (Global resource)
resource "google_compute_network" "main" {
  project                 = var.project_id
  name                    = "${var.environment}-vpc"
  auto_create_subnetworks = false
}

# The subnet for our application servers (Regional resource)
resource "google_compute_subnetwork" "app" {
  project                  = var.project_id
  name                     = "${var.environment}-app-subnet"
  ip_cidr_range            = var.subnet_cidr
  network                  = google_compute_network.main.id
  region                   = var.region
  private_ip_google_access = true
}

# Reserve an IP range for the private connection to Cloud SQL
resource "google_compute_global_address" "private_ip_address" {
  project      = var.project_id
  name         = "private-ip-for-gcp-services"
  purpose      = "VPC_PEERING"
  address_type = "INTERNAL"
  prefix_length = 16
  network      = google_compute_network.main.id
}

# Create the private connection for managed services like Cloud SQL
resource "google_service_networking_connection" "private_vpc_connection" {
  network                 = google_compute_network.main.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_address.name]
}

# Firewall rule: Allow traffic from the Load Balancer and Health Checkers
resource "google_compute_firewall" "allow_lb_health_check" {
  project = var.project_id
  name    = "${var.environment}-allow-lb-health-check"
  network = google_compute_network.main.name
  allow {
    protocol = "tcp"
    ports    = ["8080"] # The port our Go application listens on
  }
  # These are the official IP ranges for GCP Load Balancers and Health Checks
  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  target_tags   = ["go-api-server"]
}

# Firewall rule: Allow SSH access via the secure Identity-Aware Proxy
resource "google_compute_firewall" "allow_ssh_via_iap" {
  project = var.project_id
  name    = "${var.environment}-allow-iap-ssh"
  network = google_compute_network.main.name
  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
  # This is the official IP range for GCP's IAP service
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["go-api-server"]
}


# Output the network name for other modules to use
output "network_name" {
  value = google_compute_network.main.name
}

output "subnetwork_name" {
  value = google_compute_subnetwork.app.name
}