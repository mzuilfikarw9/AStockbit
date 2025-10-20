variable "project_id" { type = string }
variable "region" { type = string }
variable "environment" { type = string }
variable "subnet_cidr" { type = string }
variable "db_tier" { type = string }
variable "db_username" { type = string }
variable "db_password" { type = string; sensitive = true }
variable "instance_type" { type = string }
variable "min_size" { type = number }
variable "max_size" { type = number }
variable "desired_capacity" { type = number }
variable "docker_image" { type = string }
variable "domain_name" { type = string }