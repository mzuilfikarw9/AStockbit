resource "google_sql_database_instance" "main" {
  project          = var.project_id
  name             = "${var.environment}-pg-instance"
  database_version = "POSTGRES_13"
  region           = var.region

  settings {
    tier = var.db_tier
    # This enables the High Availability (HA) configuration
    availability_type = "REGIONAL" 
    
    ip_configuration {
      ipv4_enabled    = false
      private_network = "projects/${var.project_id}/global/networks/${var.network_name}"
    }
    
    backup_configuration {
      enabled = true
    }
  }

  # Ensure the private connection is ready before creating the DB
  depends_on = [var.private_service_connection]
}

resource "google_sql_user" "app_user" {
  project  = var.project_id
  instance = google_sql_database_instance.main.name
  name     = var.db_username
  password = var.db_password
}

output "private_ip_address" {
  value = google_sql_database_instance.main.private_ip_address
}