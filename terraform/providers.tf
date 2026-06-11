# providers.tf
# Configure the AWS provider. The region is driven by a variable (default
# us-east-1). Every resource created by this provider automatically receives
# the common tag map via `default_tags`, which keeps cost-allocation and
# ownership tagging consistent across the whole stack.

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

# Common tags applied to every resource. Centralizing them here means we only
# edit one place to retag the entire architecture.
locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }

  # Convenient name prefix, e.g. "threetier-dev".
  name_prefix = "${var.project_name}-${var.environment}"
}
