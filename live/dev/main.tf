terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 4.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

module "vpc" {
  source      = "../../modules/vpc"
  project_id  = var.project_id
  environment = var.environment
  region      = var.region
  subnet_cidr = var.subnet_cidr
}

module "database" {
  source                       = "../../modules/database"
  project_id                   = var.project_id
  environment                  = var.environment
  region                       = var.region
  network_name                 = module.vpc.network_name
  db_tier                      = var.db_tier
  db_username                  = var.db_username
  db_password                  = var.db_password
  private_service_connection = module.vpc.private_service_connection # Explicit dependency
}

module "compute" {
  source          = "../../modules/compute"
  project_id      = var.project_id
  environment     = var.environment
  region          = var.region
  network_name    = module.vpc.network_name
  subnetwork_name = module.vpc.subnetwork_name
  instance_type   = var.instance_type
  min_size        = var.min_size
  max_size        = var.max_size
  desired_capacity= var.desired_capacity
  docker_image    = var.docker_image
  domain_name     = var.domain_name
}

output "service_ip_address" {
  description = "Public IP for the load balancer. Point your Cloud DNS A record here."
  value       = module.compute.load_balancer_ip
}