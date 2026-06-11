# versions.tf
# Pin the Terraform core version and required providers so that everyone who
# runs this code uses compatible tooling. Pinning versions is a production
# best practice that prevents "works on my machine" drift.

terraform {
  # Terraform 1.5+ is required (supports the latest syntax used here).
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0" # AWS provider 5.x line
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}
