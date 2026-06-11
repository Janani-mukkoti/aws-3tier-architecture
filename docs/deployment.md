# Deployment Guide

Step-by-step instructions to deploy and tear down the 3-tier architecture.

> **Cost warning:** Applying this stack creates billable AWS resources (NAT
> Gateway, ALB, EC2 instances, and a Multi-AZ RDS instance). Run
> `terraform destroy` when you are finished to stop charges.

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.5
- AWS account and credentials configured (e.g. `aws configure`, environment
  variables, or an SSO profile). The credentials need permission to create
  VPC, EC2, ELB, IAM, and RDS resources.
- Default region: `us-east-1` (override via the `aws_region` variable).

## 1. Configure variables

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and set db_username / db_password.
```

`terraform.tfvars` is git-ignored, so your credentials never get committed.

> **Production note:** Do not keep database passwords in a tfvars file for real
> environments. Source them from **AWS Secrets Manager** or **SSM Parameter
> Store** and reference them with a data source instead.

## 2. Initialize

```bash
terraform init
```

This downloads the AWS provider. By default state is stored locally. To use the
S3 + DynamoDB remote backend, follow the instructions in `backend.tf`.

## 3. Review the plan

```bash
terraform plan
```

Inspect the proposed resources. You should see the VPC, subnets, IGW, NAT
gateway, security groups, ALB, launch template, ASG, scaling policy, IAM role,
and the RDS instance.

## 4. Apply

```bash
terraform apply
```

Type `yes` to confirm. Provisioning takes roughly 10–15 minutes, mostly due to
the Multi-AZ RDS instance.

## 5. Verify

```bash
terraform output alb_dns_name
```

Open the printed DNS name in a browser. You should see the demo page with the
serving instance's ID and Availability Zone. Refresh a few times — the ALB
spreads requests across instances in both AZs.

## 6. Teardown / Cleanup

```bash
terraform destroy
```

Type `yes` to confirm. This removes every resource created by the stack so you
stop incurring charges.

## Troubleshooting

- **Targets unhealthy:** allow ~2 minutes for `user_data` to install httpd; the
  health check grace period is 120s.
- **RDS create is slow:** Multi-AZ instances take longer to provision; this is
  expected.
- **AZ mismatch:** if you change `aws_region`, also update
  `availability_zones` to match the new region.
