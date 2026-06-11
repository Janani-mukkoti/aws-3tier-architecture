# outputs.tf
# Useful values surfaced after `terraform apply`.

output "alb_dns_name" {
  description = "Public DNS name of the Application Load Balancer. Open this in a browser to reach the app."
  value       = aws_lb.web.dns_name
}

output "vpc_id" {
  description = "ID of the VPC created for the architecture."
  value       = aws_vpc.main.id
}

output "rds_endpoint" {
  description = "Connection endpoint (host:port) for the RDS MySQL instance."
  value       = aws_db_instance.main.endpoint
}
