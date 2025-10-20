project_id       = "stockbit-project-dev"
region           = "us-central1"
environment      = "dev"
subnet_cidr      = "10.10.1.0/24"
domain_name      = "dev.example.com" 
instance_type    = "e2-medium"
min_size         = 1
max_size         = 2
desired_capacity = 1


db_tier          = "db-g1-small"
db_username      = "appuser"
db_password      = "REALLY_SECURE_PASSWORD_DEV_2025" # In prod, use Secret Manager!


docker_image     = "gcr.io/google-samples/hello-app:1.0" # Placeholder, this will be replaced by your CI/CD pipeline