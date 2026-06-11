# rds.tf
# Data tier: RDS MySQL 8.x, Multi-AZ, deployed across the two private "db"
# subnets and reachable only from the web tier security group. The instance is
# never publicly accessible.

# Subnet group telling RDS which subnets it may place instances in. Two subnets
# in different AZs are required for a Multi-AZ deployment.
resource "aws_db_subnet_group" "main" {
  name       = "${local.name_prefix}-db-subnet-group"
  subnet_ids = aws_subnet.db[*].id

  tags = {
    Name = "${local.name_prefix}-db-subnet-group"
  }
}

resource "aws_db_instance" "main" {
  identifier     = "${local.name_prefix}-mysql"
  engine         = "mysql"
  engine_version = var.db_engine_version
  instance_class = var.db_instance_class

  allocated_storage = var.db_allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  # High availability: RDS maintains a synchronous standby in a second AZ and
  # fails over automatically.
  multi_az = true

  # Networking: private subnets only, locked down to the web tier SG.
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false

  # Operational settings appropriate for a demo. Tighten/limit for production.
  backup_retention_period = 7
  skip_final_snapshot     = true
  deletion_protection     = false
  apply_immediately       = true

  tags = {
    Name = "${local.name_prefix}-mysql"
  }
}
