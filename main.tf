# ---------------------- Task - 1 ---------------------- SubTask - 2 ----------------------
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "project-vpc"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "project-igw"
  }
}

# Public Subnets
resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_a_cidr
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true  # Instances in public subnets get public IPs

  tags = {
    Name = "public-subnet-a"
  }
}

resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_b_cidr
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet-b"
  }
}

# Private Subnets
resource "aws_subnet" "private_a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_subnet_a_cidr
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = false

  tags = {
    Name = "private-subnet-a"
  }
}

resource "aws_subnet" "private_b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.private_subnet_b_cidr
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = false

  tags = {
    Name = "private-subnet-b"
  }
}

# NAT Gateway Resources
resource "aws_eip" "nat_eip" {
  domain = "vpc"

  tags = {
    Name = "nat-eip"
  }

  depends_on = [aws_internet_gateway.igw]  # Ensures IGW exists first
}

resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat_eip.id
  subnet_id     = aws_subnet.public_a.id  # NAT lives in a public subnet

  tags = {
    Name = "project-nat-gateway"
  }

  depends_on = [aws_internet_gateway.igw]
}

# Route Tables
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "public-route-table"
  }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = {
    Name = "private-route-table"
  }
}

# Route Table Associations - All 4 subnets explicitly defined
resource "aws_route_table_association" "public_a_assoc" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_b_assoc" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private_a_assoc" {
  subnet_id      = aws_subnet.private_a.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_b_assoc" {
  subnet_id      = aws_subnet.private_b.id
  route_table_id = aws_route_table.private.id
}


# ---------------------- Task - 1 ---------------------- SubTask - 3 ----------------------

# Data source to dynamically get your current public IP
data "http" "myip" {
  url = "http://ipv4.icanhazip.com"
}

data "aws_ec2_instance_types" "free_tier" {
  filter {
    name   = "free-tier-eligible"
    values = ["true"]
  }
}

# Variable for your SSH public key (replace with your actual deploy-key.pub content)
variable "public_key" {
  description = "Content of your SSH public key (from ~/.ssh/deploy-key.pub)"
  type        = string
  default     = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQD9CCnlmnTNYYwiKMnxmEFHeuDorgMHem/MyBQ/DWLngvjHerdb3biWk4m8m7x4Oecy3YXQYIJSuHVqdru3RV1KF4IiaoQG/rgLUqup5R5jMXgx8D9N4BHZRK8yjBv1w12CAL5nlLHZ/wRXDIj/UMQboO5b1KTKHf35Mt0bQpVJgWq1nx1eqiBuwgwHFIRSVhGbLUXIKely95hvMA9p95lAVnQWngBrKVh8dfERIM1LIFHaEYZ3foAVRVwUYEMzB5Kgsb/12/A0SytaFHfPpgXaLF2eLZC18PFQVp2OcELOx5Jqz/EbkWVY2yNDyESJyKRIE0CS6WDpv73NP0bcZ6WOXhba32UeO3EE/fc9E3HCufONvEer+5v+ytXcTqUTp8CXmxod4UB8Yc/AtsLYjU5WqXRoL39GaYxvtl8c7n8q3y7Zaj2yYAr3z90/bzbpzy9VDALqL4IHN+yF2CN1c5KsIhEPeRi0ugawdb04KkjdQuYPga35+xEpyNn4Fel4sXE= snehap@Gs-MacBook-Pro.local"  
}

# SSH Key Pair for all instances
resource "aws_key_pair" "deploy" {
  key_name   = "deploy-key"
  public_key = var.public_key

  tags = {
    Name = "project-deploy-key"
  }
}

# Security Group for Bastion Host
resource "aws_security_group" "bastion" {
  name        = "bastion-sg"
  description = "Allow SSH from my IP to bastion only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${chomp(data.http.myip.response_body)}/32"]
  }

  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "bastion-sg"
  }
}

# Security Group for Private Instances (Jenkins and App)
resource "aws_security_group" "private_instances" {
  name        = "private-instances-sg"
  description = "Allow all traffic from within VPC, all egress"
  vpc_id      = aws_vpc.main.id
  
  ingress {
    description = "All traffic from VPC CIDR"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "private-instances-sg"
  }
}

# Security Group for Public Web (ALB)
resource "aws_security_group" "public_web" {
  name        = "public-web-sg"
  description = "Allow HTTP from my IP to ALB"
  vpc_id      = aws_vpc.main.id
  
  ingress {
    description = "HTTP from my IP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["${chomp(data.http.myip.response_body)}/32"]
  }

  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "public-web-sg"
  }
}

# EC2 Instance: Bastion Host
resource "aws_instance" "bastion" {
  ami                         = "ami-0ecb62995f68bb549"
  instance_type               = "c7i-flex.large"                         // data.aws_ec2_instance_types.free_tier.instance_types[0]
  subnet_id                   = aws_subnet.public_a.id
  vpc_security_group_ids      = [aws_security_group.bastion.id]
  key_name                    = aws_key_pair.deploy.key_name
  associate_public_ip_address = true
  
  tags = {
    Name = "bastion-host"
  }
}

# EC2 Instance: Jenkins Server
resource "aws_instance" "jenkins" {
  ami                         = "ami-0ecb62995f68bb549"
  instance_type               = "c7i-flex.large"                         // data.aws_ec2_instance_types.free_tier.instance_types[0]
  subnet_id                   = aws_subnet.private_a.id
  vpc_security_group_ids      = [aws_security_group.private_instances.id]
  key_name                    = aws_key_pair.deploy.key_name
  associate_public_ip_address = false  # Private instance - no public IP
  iam_instance_profile        = aws_iam_instance_profile.ecr_profile.name

  tags = {
    Name = "jenkins-server"
  }
}

# EC2 Instance: Application Server
resource "aws_instance" "app" {
  ami                         = "ami-0ecb62995f68bb549"
  instance_type               = "c7i-flex.large"                         // data.aws_ec2_instance_types.free_tier.instance_types[0]
  subnet_id                   = aws_subnet.private_b.id
  vpc_security_group_ids      = [aws_security_group.private_instances.id]
  key_name                    = aws_key_pair.deploy.key_name
  associate_public_ip_address = false  # Private instance - no public IP
  iam_instance_profile        = aws_iam_instance_profile.ecr_profile.name

  tags = {
    Name = "app-server"
  }
}

# ---------------------- Task - 2 ---------------------- SubTask - 3 ----------------------

resource "aws_lb" "main" {
  name               = "project-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.public_web.id]
  subnets            = [aws_subnet.public_a.id, aws_subnet.public_b.id]
}

resource "aws_lb_target_group" "jenkins_tg" {
  port     = 8080
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
}

resource "aws_lb_target_group" "result_tg" {
  port     = 8082
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
}

resource "aws_lb_target_group" "vote_tg" {
  port     = 8081
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
}

resource "aws_lb_target_group_attachment" "jenkins" {
  target_group_arn = aws_lb_target_group.jenkins_tg.arn
  target_id        = aws_instance.jenkins.id
  port             = 8080
}

resource "aws_lb_target_group_attachment" "result" {
  target_group_arn = aws_lb_target_group.result_tg.arn
  target_id        = aws_instance.jenkins.id
  port             = 8082
}

resource "aws_lb_target_group_attachment" "vote" {
  target_group_arn = aws_lb_target_group.vote_tg.arn
  target_id        = aws_instance.jenkins.id
  port             = 8081
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type = "fixed-response"
    fixed_response {
      content_type = "text/plain"
      message_body = "Not Found"
      status_code  = 404
    }
  }
}

resource "aws_lb_listener_rule" "jenkins" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 100
  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.jenkins_tg.arn
  }
  condition {
    path_pattern {
      values = ["/jenkins", "/jenkins/*"]
    }
  }
}

# ---------------------- Task - 2 ---------------------- SubTask - 4 ----------------------

# ECR Repository for Vote Images
resource "aws_ecr_repository" "vote_repo" {
  name                 = "node-app-vote-repo"
  image_tag_mutability = "MUTABLE"  # Allows overwriting tags like 'latest'

  image_scanning_configuration {
    scan_on_push = true  # Auto-scan images for vulnerabilities
  }

  tags = {
    Name = "node-app-vote-ecr-repo"
  }
}

# ECR Repository for Result Images
resource "aws_ecr_repository" "result_repo" {
  name                 = "node-app-result-repo"
  image_tag_mutability = "MUTABLE"  # Allows overwriting tags like 'latest'

  image_scanning_configuration {
    scan_on_push = true  # Auto-scan images for vulnerabilities
  }

  tags = {
    Name = "node-app-result-ecr-repo"
  }
}

# ECR Repository for Worker Images
resource "aws_ecr_repository" "worker_repo" {
  name                 = "node-app-worker-repo"
  image_tag_mutability = "MUTABLE"  # Allows overwriting tags like 'latest'

  image_scanning_configuration {
    scan_on_push = true  # Auto-scan images for vulnerabilities
  }

  tags = {
    Name = "node-app-worker-ecr-repo"
  }
}

# IAM Role for EC2 Instances to Access ECR
resource "aws_iam_role" "ecr_access" {
  name = "ecr-access-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = {
    Name = "ecr-access-role"
  }
}

# Attach Managed Policy for ECR PowerUser Access
resource "aws_iam_role_policy_attachment" "ecr_poweruser" {
  role       = aws_iam_role.ecr_access.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
}

# Instance Profile to Attach Role to EC2 Instances
resource "aws_iam_instance_profile" "ecr_profile" {
  name = "ecr-profile"
  role = aws_iam_role.ecr_access.name

  tags = {
    Name = "ecr-instance-profile"
  }
}