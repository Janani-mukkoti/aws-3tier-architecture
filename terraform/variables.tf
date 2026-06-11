# variables.tf
# All input variables for the 3-tier architecture. Sensible defaults are
# provided so the stack can be deployed with minimal configuration, while
# secrets (DB credentials) are left without defaults so they MUST be supplied.

############################
# General / tagging
############################

variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Short project name used for tagging and resource naming."
  type        = string
  default     = "threetier"
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
  default     = "dev"
}

############################
# Networking
############################

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of two Availability Zones to spread subnets across."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]

  validation {
    condition     = length(var.availability_zones) == 2
    error_message = "Exactly two Availability Zones are required for this architecture."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for the two public subnets (one per AZ)."
  type        = list(string)
  default     = ["10.0.0.0/24", "10.0.1.0/24"]
}

variable "app_subnet_cidrs" {
  description = "CIDR blocks for the two private application subnets (one per AZ)."
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.11.0/24"]
}

variable "db_subnet_cidrs" {
  description = "CIDR blocks for the two private database subnets (one per AZ)."
  type        = list(string)
  default     = ["10.0.20.0/24", "10.0.21.0/24"]
}

############################
# Compute / Auto Scaling
############################

variable "instance_type" {
  description = "EC2 instance type for the web tier."
  type        = string
  default     = "t3.micro"
}

variable "asg_min_size" {
  description = "Minimum number of instances in the Auto Scaling Group."
  type        = number
  default     = 2
}

variable "asg_desired_capacity" {
  description = "Desired number of instances in the Auto Scaling Group."
  type        = number
  default     = 2
}

variable "asg_max_size" {
  description = "Maximum number of instances in the Auto Scaling Group."
  type        = number
  default     = 4
}

variable "cpu_target_value" {
  description = "Target average CPU utilization (percent) for the scaling policy."
  type        = number
  default     = 50
}

############################
# Database (RDS MySQL)
############################

variable "db_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t3.micro"
}

variable "db_engine_version" {
  description = "MySQL engine version (8.x)."
  type        = string
  default     = "8.0"
}

variable "db_allocated_storage" {
  description = "Allocated storage for RDS in GiB."
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Initial database name created inside the RDS instance."
  type        = string
  default     = "appdb"
}

variable "db_username" {
  description = "Master username for the RDS MySQL instance."
  type        = string
  # No default: must be supplied via terraform.tfvars (never committed).
  sensitive = true
}

variable "db_password" {
  description = "Master password for the RDS MySQL instance. In production, source this from AWS Secrets Manager / SSM Parameter Store instead of a tfvars file."
  type        = string
  # No default: must be supplied via terraform.tfvars (never committed).
  sensitive = true
}
