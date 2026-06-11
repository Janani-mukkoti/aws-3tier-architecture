# vpc.tf
# Network foundation for the 3-tier architecture.
#
# Layout (per the architecture diagram):
#   - 1 VPC (10.0.0.0/16) spanning 2 Availability Zones.
#   - 2 public subnets        -> host the ALB and the NAT gateway.
#   - 2 private "app" subnets -> host the EC2 Auto Scaling Group (web tier).
#   - 2 private "db" subnets  -> host the RDS instance (data tier).
#   - 1 Internet Gateway      -> public egress/ingress.
#   - 1 NAT Gateway (+EIP)    -> egress-only internet for private subnets.
#
# A single NAT gateway is used to keep cost down for a portfolio/demo. For a
# production-grade HA setup you would deploy one NAT gateway per AZ so that an
# AZ failure does not cut off egress for the other AZ.

############################
# VPC
############################

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${local.name_prefix}-vpc"
  }
}

############################
# Internet Gateway
############################

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${local.name_prefix}-igw"
  }
}

############################
# Subnets
############################

# Public subnets (one per AZ). map_public_ip_on_launch = true so the NAT
# gateway / any public instances get a public IP automatically.
resource "aws_subnet" "public" {
  count                   = length(var.public_subnet_cidrs)
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "${local.name_prefix}-public-${var.availability_zones[count.index]}"
    Tier = "public"
  }
}

# Private application subnets (one per AZ) for the web/app tier.
resource "aws_subnet" "app" {
  count             = length(var.app_subnet_cidrs)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.app_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = "${local.name_prefix}-app-${var.availability_zones[count.index]}"
    Tier = "app"
  }
}

# Private database subnets (one per AZ) for the data tier.
resource "aws_subnet" "db" {
  count             = length(var.db_subnet_cidrs)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.db_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = "${local.name_prefix}-db-${var.availability_zones[count.index]}"
    Tier = "db"
  }
}

############################
# NAT Gateway (single, in the first public subnet)
############################

# Elastic IP for the NAT gateway.
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${local.name_prefix}-nat-eip"
  }

  # The IGW must exist before an EIP is associated with a NAT gateway.
  depends_on = [aws_internet_gateway.main]
}

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name = "${local.name_prefix}-nat"
  }

  depends_on = [aws_internet_gateway.main]
}

############################
# Route tables
############################

# Public route table: default route to the Internet Gateway.
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${local.name_prefix}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Private route table: default route to the NAT gateway for egress only.
# Both the app and db subnets share this private route table.
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }

  tags = {
    Name = "${local.name_prefix}-private-rt"
  }
}

resource "aws_route_table_association" "app" {
  count          = length(aws_subnet.app)
  subnet_id      = aws_subnet.app[count.index].id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "db" {
  count          = length(aws_subnet.db)
  subnet_id      = aws_subnet.db[count.index].id
  route_table_id = aws_route_table.private.id
}
