# Screenshots

Capture these after running `terraform apply` to document the working
deployment. Add the image files to this folder and reference them from the
main `README.md`.

Suggested screenshots:

1. **`terraform-apply.png`** — the tail of `terraform apply` output showing
   `Apply complete!` and the `alb_dns_name`, `vpc_id`, and `rds_endpoint`
   outputs.
2. **`app-page.png`** — the demo web page in a browser (served via the ALB DNS
   name) showing the instance ID and Availability Zone.
3. **`app-page-refresh.png`** — a second load of the page showing a *different*
   instance ID / AZ, demonstrating load balancing across both AZs.
4. **`alb-target-group.png`** — the EC2 console Target Group page showing 2
   healthy targets.
5. **`asg.png`** — the Auto Scaling Group page showing desired/min/max capacity
   and instances spread across two AZs.
6. **`rds-multiaz.png`** — the RDS console showing the MySQL instance with
   Multi-AZ enabled and "Publicly accessible: No".
7. **`vpc-resource-map.png`** — the VPC resource map showing public/app/db
   subnets across two AZs.
