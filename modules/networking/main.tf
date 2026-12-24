resource "aws_vpc" "terraform_multi_tier_lab" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = var.project
  }
}
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.terraform_multi_tier_lab.id

  tags = {
    Name = var.project
  }
}
resource "aws_subnet" "public_subnet" {
  count                   = length(var.public_subnets)
  vpc_id                  = aws_vpc.terraform_multi_tier_lab.id
  cidr_block              = var.public_subnets[count.index]
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project} - public - ${count.index + 1}"
  }
}
resource "aws_subnet" "private_subnet" {
  count             = length(var.private_subnets)
  cidr_block        = var.private_subnets[count.index]
  availability_zone = var.azs[count.index]
  vpc_id            = aws_vpc.terraform_multi_tier_lab.id
  tags = {
    Name = "${var.project} - private - ${count.index + 1}"
  }
}
resource "aws_subnet" "database_subnet" {
  count             = length(var.database_subnets)
  vpc_id            = aws_vpc.terraform_multi_tier_lab.id
  cidr_block        = var.database_subnets[count.index]
  availability_zone = var.azs[count.index]

  tags = { Name = "${var.project}-database-${count.index + 1}" }
}
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${var.project}-nat-eip"
  }
}
resource "aws_nat_gateway" "ngw" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public_subnet[0].id
  depends_on    = [aws_internet_gateway.igw]

  tags = { Name = "${var.project}-nat" }
}
resource "aws_route_table" "public_rtb" {
  vpc_id = aws_vpc.terraform_multi_tier_lab.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = { Name = "${var.project}-public-rtb" }
}
resource "aws_route_table" "private_rtb" {
  vpc_id = aws_vpc.terraform_multi_tier_lab.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.ngw.id
  }

  tags = { Name = "${var.project}-private-rtb" }
}
resource "aws_route_table" "database" {
  vpc_id = aws_vpc.terraform_multi_tier_lab.id

  tags = { Name = "${var.project}-database-rtb" }
}
resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public_subnet)
  subnet_id      = aws_subnet.public_subnet[count.index].id
  route_table_id = aws_route_table.public_rtb.id
}
resource "aws_route_table_association" "private" {
  count          = length(aws_subnet.private_subnet)
  subnet_id      = aws_subnet.private_subnet[count.index].id
  route_table_id = aws_route_table.private_rtb.id
}
resource "aws_route_table_association" "database" {
  count          = length(aws_subnet.database_subnet)
  subnet_id      = aws_subnet.database_subnet[count.index].id
  route_table_id = aws_route_table.database.id
}
resource "aws_security_group" "lb" {
  name        = "${var.project}-lb-sg"
  description = "Allow HTTP from internet to load balancer"
  vpc_id      = aws_vpc.terraform_multi_tier_lab.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-lb-sg" }
}

resource "aws_security_group" "web" {
  name        = "${var.project}-web-sg"
  description = "Allow HTTP from load balancer to EC2"
  vpc_id      = aws_vpc.terraform_multi_tier_lab.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.lb.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-web-sg" }
}

resource "aws_security_group" "db" {
  name        = "${var.project}-db-sg"
  description = "Allow database traffic from EC2 to RDS"
  vpc_id      = aws_vpc.terraform_multi_tier_lab.id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
  }

  tags = { Name = "${var.project}-db-sg" }
}


