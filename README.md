# AWS 3-Tier Highly Available Web Architecture

Production-style Terraform that provisions a highly available **3-tier web
application** on AWS: an internet-facing Application Load Balancer in front of
an EC2 Auto Scaling Group (web tier) in private subnets, backed by a Multi-AZ
RDS MySQL database (data tier). Everything spans two Availability Zones for
fault tolerance, with tiered security groups enforcing least-privilege traffic
between layers and a NAT gateway providing private-subnet egress. This repo is
**build-only** — the code is complete and ready for you to deploy yourself.

## Architecture

```mermaid
flowchart TB
    Internet(("Internet"))

    subgraph VPC["VPC 10.0.0.0/16"]
        IGW["Internet Gateway"]

        subgraph Public["Public subnets (2 AZs)"]
            ALB["Application Load Balancer<br/>(HTTP :80)"]
            NAT["NAT Gateway + EIP"]
        end

        subgraph App["Private app subnets (2 AZs)"]
            ASG["Auto Scaling Group<br/>EC2 web tier (min 2 / max 4)"]
        end

        subgraph Db["Private db subnets (2 AZs)"]
            RDS[("RDS MySQL 8.x<br/>Multi-AZ")]
        end
    end

    Internet --> IGW --> ALB
    ALB -->|HTTP :80| ASG
    ASG -->|MySQL :3306| RDS
    ASG -->|egress| NAT --> IGW
```

## Skills / Tech

- **AWS:** VPC, Subnets, Internet Gateway, NAT Gateway + EIP, Route Tables,
  Application Load Balancer, Target Groups, EC2 Launch Templates, Auto Scaling
  Groups, Target-Tracking Scaling, RDS MySQL (Multi-AZ), IAM Roles / Instance
  Profiles, Security Groups, SSM Session Manager.
- **Infrastructure as Code:** Terraform (>= 1.5), AWS provider (~> 5.0),
  `templatefile`, SSM parameter data source for AMI resolution, remote-state
  backend example (S3 + DynamoDB).
- **Practices:** multi-AZ high availability, least-privilege tiered networking,
  encryption at rest, IMDSv2 enforcement, consistent resource tagging,
  versioning/pinning, secrets kept out of version control.

## Repository layout

```
.
├── terraform/                 # All infrastructure as code
│   ├── versions.tf            # Terraform & provider version pins
│   ├── providers.tf           # AWS provider + common tags / locals
│   ├── variables.tf           # Input variables
│   ├── vpc.tf                 # VPC, subnets, IGW, NAT, routes
│   ├── security_groups.tf     # alb_sg / web_sg / db_sg
│   ├── alb.tf                 # ALB, target group, listener
│   ├── compute.tf             # Launch template, ASG, scaling policy
│   ├── rds.tf                 # RDS MySQL (Multi-AZ) + subnet group
│   ├── iam.tf                 # EC2 role + instance profile (SSM)
│   ├── outputs.tf             # alb_dns_name, vpc_id, rds_endpoint
│   ├── backend.tf             # Commented S3 + DynamoDB backend example
│   ├── user_data.sh.tftpl     # Web server bootstrap script
│   └── terraform.tfvars.example
├── docs/                      # architecture.md, deployment.md
├── diagrams/                  # Mermaid source for the diagram above
└── screenshots/               # Where to drop post-deploy screenshots
```

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) **>= 1.5**
- An AWS account with credentials configured (`aws configure`, env vars, or SSO)
  able to create VPC, EC2, ELB, IAM, and RDS resources.
- Default region: **us-east-1** (override via the `aws_region` variable; if you
  change region, update `availability_zones` too).

## Deploy / Run

```bash
cd terraform

# 1. Provide variables (terraform.tfvars is git-ignored)
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars -> set db_username / db_password

# 2. Initialize providers
terraform init

# 3. Review the plan
terraform plan

# 4. Create the infrastructure (~10–15 min, mostly RDS)
terraform apply

# 5. Get the load balancer URL and open it in a browser
terraform output alb_dns_name
```

Refresh the page a few times — the ALB distributes requests across instances in
both Availability Zones, and each response shows the serving instance's ID and
AZ. See `docs/deployment.md` for full details.

## Teardown / Cleanup

```bash
cd terraform
terraform destroy
```

This removes every resource the stack created so you stop incurring charges.

## Cost notes

Applying this stack creates **billable** resources. The main cost drivers are:

- **NAT Gateway** — hourly charge + data processing (often the largest line item
  in a demo).
- **Application Load Balancer** — hourly charge + LCU usage.
- **EC2 instances** — 2× `t3.micro` by default (Auto Scaling Group).
- **RDS MySQL Multi-AZ** — `db.t3.micro` with a standby replica (roughly double
  a single-AZ instance).

To minimize cost: deploy, capture your screenshots, then run `terraform destroy`
promptly. Some resources may fall within the AWS Free Tier on new accounts, but
the NAT Gateway and Multi-AZ RDS generally do not.

## Security notes

- Database credentials are supplied via variables and kept out of git
  (`*.tfvars` is ignored; only `terraform.tfvars.example` is committed). For
  production, source them from **AWS Secrets Manager** or **SSM Parameter
  Store**.
- Tiered security groups enforce least privilege (ALB → web → db).
- RDS is encrypted at rest and not publicly accessible.
- EC2 uses IMDSv2 and SSM Session Manager (no SSH keys / bastion required).

## Resume bullet

> Designed and deployed a highly available 3-tier AWS architecture using VPC, EC2, RDS, ALB, and Auto Scaling with infrastructure automation.

## License

[MIT](LICENSE) © 2026 Janani Mukkoti
