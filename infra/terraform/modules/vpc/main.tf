resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

resource "aws_subnet" "public" {
  count                   = 2
  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index + 1)
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = var.map_public_ip_on_launch

  tags = {
    Name = "${var.project_name}-public-${count.index + 1}"
  }
}

resource "aws_subnet" "private" {
  count             = 2
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 10)
  availability_zone = var.azs[count.index]

  tags = {
    Name = "${var.project_name}-private-${count.index + 1}"
  }
}

resource "aws_eip" "nat" {
  count  = var.enable_nat_gateway ? 1 : 0
  domain = "vpc"

  tags = {
    Name = "${var.project_name}-nat-eip"
  }
}

resource "aws_nat_gateway" "nat" {
  count         = var.enable_nat_gateway ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name = "${var.project_name}-nat"
  }

  depends_on = [aws_internet_gateway.igw]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  count          = 2
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  dynamic "route" {
    for_each = var.enable_nat_gateway ? [1] : []
    content {
      cidr_block     = "0.0.0.0/0"
      nat_gateway_id = aws_nat_gateway.nat[0].id
    }
  }

  tags = {
    Name = "${var.project_name}-private-rt"
  }
}

resource "aws_route_table_association" "private" {
  count          = 2
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

# Free Gateway VPC Endpoints keep S3 & DynamoDB traffic on AWS Bangkok backbone
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.public.id, aws_route_table.private.id]

  tags = {
    Name = "${var.project_name}-s3-ep"
  }
}

resource "aws_vpc_endpoint" "dynamodb" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${var.aws_region}.dynamodb"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.public.id, aws_route_table.private.id]

  tags = {
    Name = "${var.project_name}-ddb-ep"
  }
}

# Least-privilege Security Group Chain
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-sg-alb"
  description = "Allow HTTP/HTTPS from authorized CIDR only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP redirect or mvp-demo listener"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  ingress {
    description = "HTTPS TLS 1.3 listener"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  egress {
    description = "ALB egress"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = var.restrict_sg_egress ? [var.vpc_cidr] : ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "app" {
  name        = "${var.project_name}-sg-app"
  description = "Chatbot UI accepts traffic from ALB only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "HTTP from ALB"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "Chatbot UI egress"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = var.restrict_sg_egress ? [var.vpc_cidr] : ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "ingest" {
  name        = "${var.project_name}-sg-ingest"
  description = "RAG Ingestor worker egress only"
  vpc_id      = aws_vpc.main.id

  egress {
    description = "RAG Ingestor egress"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = var.restrict_sg_egress ? [var.vpc_cidr] : ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "aigw" {
  name        = "${var.project_name}-sg-aigw"
  description = "AI Gateway accepts traffic from Chatbot App and RAG Ingestor only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "HTTP from Chatbot UI and RAG Ingestor"
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id, aws_security_group.ingest.id]
  }

  egress {
    description = "AI Gateway egress"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = var.restrict_sg_egress ? [var.vpc_cidr] : ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "opensearch" {
  name        = "${var.project_name}-sg-opensearch"
  description = "OpenSearch accepts HTTPS from Chatbot App and RAG Ingestor only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "HTTPS from Chatbot UI and RAG Ingestor"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id, aws_security_group.ingest.id]
  }

  egress {
    description = "OpenSearch egress"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = var.restrict_sg_egress ? [var.vpc_cidr] : ["0.0.0.0/0"]
  }
}
