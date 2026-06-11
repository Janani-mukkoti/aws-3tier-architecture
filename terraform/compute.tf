# compute.tf
# Web tier: Launch Template + Auto Scaling Group + target-tracking scaling.
#
# The ASG launches instances into the two private "app" subnets and registers
# them with the ALB target group. A target-tracking policy keeps average CPU
# near the configured target by adding/removing instances between min and max.

############################
# AMI lookup (Amazon Linux 2023)
############################

# Resolve the latest Amazon Linux 2023 x86_64 AMI from the public SSM Parameter
# Store path. Using SSM means we always get the current patched AMI without
# hardcoding an AMI ID that goes stale.
data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

############################
# Launch Template
############################

resource "aws_launch_template" "web" {
  name_prefix   = "${local.name_prefix}-lt-"
  image_id      = data.aws_ssm_parameter.al2023_ami.value
  instance_type = var.instance_type

  # Attach the instance profile so instances can be managed via SSM.
  iam_instance_profile {
    name = aws_iam_instance_profile.ec2.name
  }

  # Only the web security group; instances live in private subnets and never
  # receive a public IP.
  vpc_security_group_ids = [aws_security_group.web.id]

  # Render the bootstrap script and base64-encode it for the API.
  user_data = base64encode(templatefile("${path.module}/user_data.sh.tftpl", {
    project_name = var.project_name
  }))

  # Enforce IMDSv2 (token required) to reduce the SSRF attack surface.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  # Tag the EC2 instances launched from this template.
  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${local.name_prefix}-web"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

############################
# Auto Scaling Group
############################

resource "aws_autoscaling_group" "web" {
  name                = "${local.name_prefix}-asg"
  min_size            = var.asg_min_size
  desired_capacity    = var.asg_desired_capacity
  max_size            = var.asg_max_size
  vpc_zone_identifier = aws_subnet.app[*].id
  target_group_arns   = [aws_lb_target_group.web.arn]

  # Use ELB health checks so unhealthy targets are replaced automatically.
  health_check_type         = "ELB"
  health_check_grace_period = 120

  launch_template {
    id      = aws_launch_template.web.id
    version = "$Latest"
  }

  # Propagate a Name tag to every instance the ASG launches.
  tag {
    key                 = "Name"
    value               = "${local.name_prefix}-web"
    propagate_at_launch = true
  }

  # Roll instances when the launch template changes.
  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

############################
# Target-tracking scaling policy (CPU)
############################

resource "aws_autoscaling_policy" "cpu_target_tracking" {
  name                   = "${local.name_prefix}-cpu-target-tracking"
  autoscaling_group_name = aws_autoscaling_group.web.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = var.cpu_target_value
  }
}
