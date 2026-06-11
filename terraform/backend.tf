# backend.tf
# Remote state backend (COMMENTED OUT by default).
#
# Storing Terraform state remotely in S3 with a DynamoDB lock table is the
# recommended pattern for team environments: state is shared, versioned, and
# protected from concurrent writes. The local default backend is fine for a
# solo demo, so this block is left commented.
#
# To enable:
#   1. Create the S3 bucket and DynamoDB table out-of-band (e.g. a separate
#      "bootstrap" Terraform stack or the AWS console). The lock table must
#      have a primary key named "LockID" (type String).
#   2. Uncomment the block below and set your bucket/table names.
#   3. Run `terraform init` and approve the state migration prompt.
#
# terraform {
#   backend "s3" {
#     bucket         = "my-terraform-state-bucket"   # globally-unique S3 bucket
#     key            = "aws-3tier-architecture/terraform.tfstate"
#     region         = "us-east-1"
#     dynamodb_table = "terraform-locks"             # DynamoDB table with LockID key
#     encrypt        = true
#   }
# }
