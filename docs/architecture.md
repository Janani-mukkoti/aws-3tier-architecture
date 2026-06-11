# Architecture

This document walks through each component of the highly available 3-tier AWS
architecture and explains the design decisions behind it.

## Diagram

```mermaid
flowchart TB
    Internet(("Internet"))

    subgraph VPC["VPC 10.0.0.0/16"]
        IGW["Internet Gateway"]

        subgraph Public["Public subnets (2 AZs)"]
            ALB["Application Load Balancer\n(HTTP :80)"]
            NAT["NAT Gateway + EIP"]
        end

        subgraph App["Private app subnets (2 AZs)"]
            ASG["Auto Scaling Group\nEC2 web tier (min 2 / max 4)"]
        end

        subgraph Db["Private db subnets (2 AZs)"]
            RDS[("RDS MySQL 8.x\nMulti-AZ")]
        end
    end

    Internet --> IGW --> ALB
    ALB -->|HTTP :80| ASG
    ASG -->|MySQL :3306| RDS
    ASG -->|egress| NAT --> IGW
```

## Tier 1 — Presentation / Load Balancing (public subnets)

- **Application Load Balancer (`alb.tf`)** — internet-facing, spread across two
  public subnets in two Availability Zones. It listens on HTTP port 80 and
  forwards to a target group that health-checks `/`. Only healthy EC2 targets
  receive traffic, which provides automatic failover when an instance or an
  entire AZ becomes unhealthy.
- **NAT Gateway (`vpc.tf`)** — gives the private instances outbound internet
  access (for package installs and SSM) without exposing them to inbound
  traffic. A single NAT gateway is used to keep demo cost low; production HA
  would use one per AZ.

## Tier 2 — Application / Web (private app subnets)

- **Launch Template (`compute.tf`)** — defines the EC2 configuration: the latest
  Amazon Linux 2023 AMI (resolved at plan time from the public SSM parameter),
  instance type, the web security group, the SSM instance profile, IMDSv2
  enforcement, and a `user_data` bootstrap that installs Apache and serves a
  page showing the instance ID and AZ.
- **Auto Scaling Group (`compute.tf`)** — launches instances into the two
  private app subnets (min 2 / desired 2 / max 4), registers them with the ALB
  target group, and uses ELB health checks to replace unhealthy instances.
- **Target-tracking scaling policy** — keeps average CPU near the configured
  target (default 50%) by adding/removing instances automatically.

## Tier 3 — Data (private db subnets)

- **RDS MySQL 8.x (`rds.tf`)** — Multi-AZ for synchronous standby and automatic
  failover, deployed into a DB subnet group spanning the two private db
  subnets, encrypted at rest, and not publicly accessible. Credentials are
  supplied via variables (never committed). In production these should come
  from AWS Secrets Manager or SSM Parameter Store.

## Networking & Security

- **VPC (`vpc.tf`)** — `10.0.0.0/16` with six subnets (public/app/db × 2 AZs),
  an Internet Gateway, public and private route tables, and associations.
- **Tiered security groups (`security_groups.tf`)** — enforce least privilege:
  - `alb_sg`: 80/443 from the internet.
  - `web_sg`: 80 from `alb_sg` only.
  - `db_sg`: 3306 from `web_sg` only.
- **IAM (`iam.tf`)** — an EC2 role + instance profile with
  `AmazonSSMManagedInstanceCore`, enabling Session Manager access without SSH
  keys or a bastion host.

## High Availability Summary

- Two Availability Zones for every tier.
- ALB distributes traffic and removes unhealthy targets.
- Auto Scaling Group maintains capacity and scales on CPU.
- RDS Multi-AZ provides a standby database with automatic failover.
