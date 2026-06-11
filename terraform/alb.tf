# alb.tf
# Internet-facing Application Load Balancer that fronts the EC2 web tier.
#
#   internet -> ALB (public subnets) -> target group -> EC2 ASG (app subnets)
#
# The ALB performs HTTP health checks against "/" and only routes traffic to
# healthy targets, which is what makes the architecture highly available.

resource "aws_lb" "web" {
  name               = "${local.name_prefix}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id

  # Safe for a demo; set to true in production to avoid accidental deletion.
  enable_deletion_protection = false

  tags = {
    Name = "${local.name_prefix}-alb"
  }
}

# Target group for the web tier. Targets are registered automatically by the
# Auto Scaling Group (see compute.tf).
resource "aws_lb_target_group" "web" {
  name     = "${local.name_prefix}-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  # HTTP health check against the root path.
  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "${local.name_prefix}-tg"
  }
}

# HTTP listener on port 80 forwarding to the web target group.
# For production, add an HTTPS (443) listener with an ACM certificate and
# redirect HTTP -> HTTPS.
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.web.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}
