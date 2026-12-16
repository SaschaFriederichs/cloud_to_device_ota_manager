# Required network setup for Cloud-to-Device OTA Manager
# - VPC
# - Public internet gateway
# - Public route table
# - Public subnet 1
# - Route table association of public subnet 1 to public route table
# - Public subnet 2
# - Route table association of public subnet 2 to public route table
# - Private route table
# - Private subnet 1
# - Route table association of private subnet 1 to private route table
# - Private subnet 2
# - Route table association of private subnet 2 to private route table
# - Load balancer security group for public instances
# - Application load balancer
# - Security group for private subnets
# - Target group for ECS Fargate
# - Listener for the application load balancer
# - Security group for VPC interface endpoints
# - Interface endpoint for ECR API
# - Interface endpoint for Docker image pulling
# - Interface endpoint for CloudWatch logs
# - Gateway endpoint for S3
# - Gateway endpoint for DynamoDB

# The VPC
resource "aws_vpc" "vpc" {
  cidr_block = var.cidr_blocks[0]
}

# Internet gateway of the VPC
resource "aws_internet_gateway" "internet_gateway" {
  vpc_id = aws_vpc.vpc.id # Association to the VPC
}

# Public route table of the VPC, AZ1 and AZ2
resource "aws_route_table" "public_route_table" {
  vpc_id = aws_vpc.vpc.id # Association to the VPC

  route {
    cidr_block = "0.0.0.0/0"
    # Association of route table to internet gateway
    gateway_id = aws_internet_gateway.internet_gateway.id
  }
}

# The public subnet of availability zone 1
resource "aws_subnet" "public_subnet_1" {
  vpc_id            = aws_vpc.vpc.id # Association to the VPC
  cidr_block        = var.cidr_blocks[1]
  availability_zone = var.availability_zones[0] # Association to AZ1
}

# Association of public subnet 1 in AZ 1 to public route table of the VPC
resource "aws_route_table_association" "public_route_table_association_1" {
  subnet_id      = aws_subnet.public_subnet_1.id
  route_table_id = aws_route_table.public_route_table.id
}

# The public subnet of availability zone 2
resource "aws_subnet" "public_subnet_2" {
  vpc_id            = aws_vpc.vpc.id # Association to the VPC
  cidr_block        = var.cidr_blocks[2]
  availability_zone = var.availability_zones[1] # Association to AZ2
}

# Association of public subnet 2 in AZ 2 to public route table of the VPC
resource "aws_route_table_association" "public_route_table_association_2" {
  subnet_id      = aws_subnet.public_subnet_2.id
  route_table_id = aws_route_table.public_route_table.id
}

# Private route table of the VPC, AZ1 and AZ2
resource "aws_route_table" "private_route_table" {
  vpc_id = aws_vpc.vpc.id # Association to the VPC

  # No route to the internet
}

# The private subnet of availability zone 1
resource "aws_subnet" "private_subnet_1" {
  vpc_id                  = aws_vpc.vpc.id # Association to the VPC
  cidr_block              = var.cidr_blocks[3]
  availability_zone       = var.availability_zones[0] # Association to AZ1
  map_public_ip_on_launch = false                     # prevent assignment of public IPs
}

# Association of private subnet 1 in AZ 1 to private route table of the VPC
resource "aws_route_table_association" "private_route_table_association_1" {
  subnet_id      = aws_subnet.private_subnet_1.id
  route_table_id = aws_route_table.private_route_table.id
}

# The private subnet of availability zone 2
resource "aws_subnet" "private_subnet_2" {
  vpc_id                  = aws_vpc.vpc.id # Association to the VPC
  cidr_block              = var.cidr_blocks[4]
  availability_zone       = var.availability_zones[1] # Association to AZ2
  map_public_ip_on_launch = false                     # prevent assignment of public IPs
}

# Association of private subnet 2 in AZ 2 to private route table of the VPC
resource "aws_route_table_association" "private_route_table_association_2" {
  subnet_id      = aws_subnet.private_subnet_2.id
  route_table_id = aws_route_table.private_route_table.id
}

# For the routing from public to private subnets an application load balancer is
# required
# The ALB needs a security group
# The security group decides which protocols to which ports are allowed
resource "aws_security_group" "alb_security_group" {
  name   = "alb-security-group"
  vpc_id = aws_vpc.vpc.id

  ingress { # in from any IP address to port 80 TCP 
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress { # out to any IP address any port
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Application load balancer of the VPC located in public subnets 1 and 2
# It is responsible for routing to targets in private subnet 1 or 2
resource "aws_lb" "application_load_balancer" {
  name               = "public-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_security_group.id]

  subnets = [
    aws_subnet.public_subnet_1.id,
    aws_subnet.public_subnet_2.id
  ]
}

# Security group for instances in private subnets 1 and 2
resource "aws_security_group" "private_app_security_group" {
  name   = "private-app-security-group"
  vpc_id = aws_vpc.vpc.id

  # Allows incoming traffic to private subnets only from ALB port 80 TCP
  ingress {
    from_port = 80
    to_port   = 80
    protocol  = "tcp"
    # Connection of private security group to ALB
    security_groups = [aws_security_group.alb_security_group.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Target group for ECS Fargate containers in private subnets 1 and 2
# The target group serves as address book and heath check for the ALB
resource "aws_lb_target_group" "ota_target_group" {
  name        = "ota-target-group"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = aws_vpc.vpc.id # Association to the VPC
  target_type = "ip"           # Mandatory for Amazon ECS Fargate

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

# Listener forwarding HTTP traffic from ALB to the ECS target group
resource "aws_lb_listener" "http_listener" {
  load_balancer_arn = aws_lb.application_load_balancer.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.ota_target_group.arn
  }
}