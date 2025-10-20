# Instance template defining the VMs in our instance group
resource "google_compute_instance_template" "main" {
  project      = var.project_id
  name_prefix  = "${var.environment}-instance-template-"
  machine_type = var.instance_type
  region       = var.region

  tags = ["go-api-server"] # Apply the network tag for firewall rules

  disk {
    source_image = "cos-cloud/cos-stable" # Container-Optimized OS
    auto_delete  = true
    boot         = true
  }

  network_interface {
    network    = var.network_name
    subnetwork = var.subnetwork_name
  }
  
  // The startup script installs and runs Docker.
  // The docker_image variable will be passed in from the CI/CD pipeline.
  metadata = {
    startup-script = <<-EOT
      #!/bin/bash
      docker run -d --restart=always -p 8080:8080 ${var.docker_image}
    EOT
  }

  service_account {
    scopes = ["cloud-platform"]
  }
}

# Managed Instance Group (MIG)
resource "google_compute_region_instance_group_manager" "main" {
  project            = var.project_id
  name               = "${var.environment}-mig"
  region             = var.region
  base_instance_name = "${var.environment}-vm"
  
  version {
    instance_template = google_compute_instance_template.main.id
  }

  target_size = var.desired_capacity

  auto_healing_policies {
    health_check      = google_compute_health_check.http.id
    initial_delay_sec = 60
  }
}

# Autoscaler for the MIG
resource "google_compute_region_autoscaler" "main" {
  project = var.project_id
  name    = "${var.environment}-autoscaler"
  region  = var.region
  target  = google_compute_region_instance_group_manager.main.id

  autoscaling_policy {
    min_replicas    = var.min_size
    max_replicas    = var.max_size
    cooldown_period = 60
    
    cpu_utilization {
      target = 0.7 # Target 70% CPU utilization
    }
  }
}

# --- Global Load Balancer Components ---

resource "google_compute_health_check" "http" {
  project = var.project_id
  name    = "${var.environment}-http-health-check"
  http_health_check {
    port = 8080
    request_path = "/health" # Assume you have a /health endpoint
  }
}

resource "google_compute_backend_service" "main" {
  project     = var.project_id
  name        = "${var.environment}-backend-service"
  protocol    = "HTTP"
  port_name   = "http"
  timeout_sec = 10
  health_checks = [google_compute_health_check.http.id]
  
  backend {
    group = google_compute_region_instance_group_manager.main.instance_group
  }
}

resource "google_compute_url_map" "main" {
  project         = var.project_id
  name            = "${var.environment}-url-map"
  default_service = google_compute_backend_service.main.id
}

resource "google_compute_target_https_proxy" "main" {
  project = var.project_id
  name    = "${var.environment}-https-proxy"
  url_map = google_compute_url_map.main.id
  ssl_certificates = [google_compute_managed_ssl_certificate.main.id]
}

resource "google_compute_managed_ssl_certificate" "main" {
  project = var.project_id
  name    = "${var.environment}-ssl-cert"
  managed {
    domains = [var.domain_name] # e.g., "example.com"
  }
}

resource "google_compute_global_address" "main" {
  project = var.project_id
  name    = "${var.environment}-static-ip"
}

resource "google_compute_global_forwarding_rule" "main" {
  project      = var.project_id
  name         = "${var.environment}-forwarding-rule"
  target       = google_compute_target_https_proxy.main.id
  ip_address   = google_compute_global_address.main.address
  port_range   = "443"
}

output "load_balancer_ip" {
  value = google_compute_global_address.main.address
}