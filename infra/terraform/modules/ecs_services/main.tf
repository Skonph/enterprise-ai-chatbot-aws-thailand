resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}

# Private Service Discovery for internal Chatbot/Ingestor -> AI Gateway calls
resource "aws_service_discovery_private_dns_namespace" "internal" {
  name = "enterprise-ai.local"
  vpc  = var.vpc_id
}

resource "aws_service_discovery_service" "aigw" {
  name = "ai-gateway"

  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.internal.id
    dns_records {
      ttl  = 10
      type = "A"
    }
    routing_policy = "MULTIVALUE"
  }

  health_check_custom_config {
    failure_threshold = 1
  }
}

# Regional ALB in ap-southeast-7 restricted to var.my_ip_cidr via SG-ALB
resource "aws_lb" "app" {
  name                       = substr("${var.project_name}-alb", 0, 32)
  internal                   = var.alb_internal
  load_balancer_type         = "application"
  drop_invalid_header_fields = true
  security_groups            = [var.sg_alb_id]
  subnets                    = var.alb_internal ? var.ecs_subnet_ids : var.public_subnet_ids
}

resource "aws_lb_target_group" "chatbot" {
  name        = substr("${var.project_name}-tg", 0, 32)
  port        = 8080
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    path                = "/health"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 30
    timeout             = 5
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.app.arn
  port              = 80
  protocol          = "HTTP"

  dynamic "default_action" {
    for_each = var.alb_certificate_arn != "" ? [1] : []
    content {
      type = "redirect"
      redirect {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
  }

  dynamic "default_action" {
    for_each = var.alb_certificate_arn == "" ? [1] : []
    content {
      type             = "forward"
      target_group_arn = aws_lb_target_group.chatbot.arn
    }
  }
}

resource "aws_lb_listener" "https" {
  count             = var.alb_certificate_arn != "" ? 1 : 0
  load_balancer_arn = aws_lb.app.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.alb_certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.chatbot.arn
  }
}

# CloudWatch Log Groups (7-day retention for low demo cost)
resource "aws_cloudwatch_log_group" "aigw" {
  name              = "/ecs/${var.project_name}/ai-gateway"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "chatbot" {
  name              = "/ecs/${var.project_name}/chatbot-ui"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "ingestor" {
  name              = "/ecs/${var.project_name}/rag-ingestor"
  retention_in_days = 7
}

# 1. AI Security & Governance Gateway Task + Service
resource "aws_ecs_task_definition" "aigw" {
  family                   = "${var.project_name}-ai-gateway"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "512"
  memory                   = "1024"
  execution_role_arn       = var.ecs_execution_role_arn
  task_role_arn            = var.aigw_task_role_arn

  container_definitions = jsonencode([
    {
      name      = "ai-gateway"
      image     = var.ai_gateway_image != "" ? var.ai_gateway_image : "${var.ecr_ai_gateway_url}:latest"
      essential = true
      portMappings = [
        { containerPort = 8000, protocol = "tcp" }
      ]
      environment = [
        { name = "AWS_REGION", value = var.aws_region },
        { name = "BEDROCK_MODEL_ID", value = var.bedrock_model_id },
        { name = "CLOUDFLARE_MODEL_ID", value = var.cloudflare_model_id },
        { name = "AUDIT_BUCKET", value = var.audit_bucket_name },
      ]
      secrets = [
        { name = "CLOUDFLARE_ACCOUNT_ID", valueFrom = var.cloudflare_account_id_secret_arn },
        { name = "CLOUDFLARE_API_TOKEN", valueFrom = var.cloudflare_api_token_secret_arn },
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.aigw.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])
}

resource "aws_ecs_service" "aigw" {
  name                  = "ai-gateway"
  cluster               = aws_ecs_cluster.main.id
  task_definition       = aws_ecs_task_definition.aigw.arn
  desired_count         = 1
  launch_type           = "FARGATE"
  wait_for_steady_state = false

  network_configuration {
    subnets          = var.ecs_subnet_ids
    security_groups  = [var.sg_aigw_id]
    assign_public_ip = var.assign_public_ip
  }

  service_registries {
    registry_arn = aws_service_discovery_service.aigw.arn
  }
}

# 2. Chatbot Web App & RAG Orchestrator Task + Service
resource "aws_ecs_task_definition" "chatbot" {
  family                   = "${var.project_name}-chatbot-ui"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = var.ecs_execution_role_arn
  task_role_arn            = var.chatbot_task_role_arn

  container_definitions = jsonencode([
    {
      name      = "chatbot-ui"
      image     = "${var.ecr_chatbot_ui_url}:latest"
      essential = true
      portMappings = [
        { containerPort = 8080, protocol = "tcp" }
      ]
      environment = [
        { name = "AWS_REGION", value = var.aws_region },
        { name = "APP_ENV", value = var.app_env },
        { name = "AUTH_MODE", value = var.auth_mode },
        { name = "AI_GATEWAY_URL", value = "http://ai-gateway.enterprise-ai.local:8000" },
        { name = "AI_GATEWAY_VIRTUAL_KEY", value = var.ai_gateway_virtual_key },
        { name = "AI_GATEWAY_ADMIN_KEY", value = var.ai_gateway_admin_key },
        { name = "BEDROCK_MODEL_ID", value = var.bedrock_model_id },
        { name = "CLOUDFLARE_MODEL_ID", value = var.cloudflare_model_id },
        { name = "OPENSEARCH_ENDPOINT", value = var.opensearch_endpoint },
        { name = "OPENSEARCH_USER", value = var.opensearch_username },
        { name = "KB_BUCKET", value = var.kb_bucket_name },
        { name = "CHAT_TABLE", value = var.dynamodb_table_name },
      ]
      secrets = [
        { name = "OPENSEARCH_PASSWORD", valueFrom = var.opensearch_password_secret_arn },
        { name = "JWT_SECRET", valueFrom = var.jwt_secret_arn },
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.chatbot.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])
}

resource "aws_ecs_service" "chatbot" {
  name                  = "chatbot-ui"
  cluster               = aws_ecs_cluster.main.id
  task_definition       = aws_ecs_task_definition.chatbot.arn
  desired_count         = 1
  launch_type           = "FARGATE"
  wait_for_steady_state = false

  network_configuration {
    subnets          = var.ecs_subnet_ids
    security_groups  = [var.sg_app_id]
    assign_public_ip = var.assign_public_ip
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.chatbot.arn
    container_name   = "chatbot-ui"
    container_port   = 8080
  }

  depends_on = [aws_lb_listener.http]
}

# 3. RAG Document Ingestion Worker Task + Service
resource "aws_ecs_task_definition" "ingestor" {
  family                   = "${var.project_name}-rag-ingestor"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = var.ecs_execution_role_arn
  task_role_arn            = var.ingestor_task_role_arn

  container_definitions = jsonencode([
    {
      name      = "rag-ingestor"
      image     = "${var.ecr_rag_ingestor_url}:latest"
      essential = true
      environment = [
        { name = "AWS_REGION", value = var.aws_region },
        { name = "SQS_QUEUE_URL", value = var.sqs_queue_url },
        { name = "AI_GATEWAY_URL", value = "http://ai-gateway.enterprise-ai.local:8000" },
        { name = "AI_GATEWAY_VIRTUAL_KEY", value = var.ai_gateway_virtual_key },
        { name = "OPENSEARCH_ENDPOINT", value = var.opensearch_endpoint },
        { name = "OPENSEARCH_USER", value = var.opensearch_username },
      ]
      secrets = [
        { name = "OPENSEARCH_PASSWORD", valueFrom = var.opensearch_password_secret_arn },
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ingestor.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])
}

resource "aws_ecs_service" "ingestor" {
  name                  = "rag-ingestor"
  cluster               = aws_ecs_cluster.main.id
  task_definition       = aws_ecs_task_definition.ingestor.arn
  desired_count         = 1
  launch_type           = "FARGATE"
  wait_for_steady_state = false

  network_configuration {
    subnets          = var.ecs_subnet_ids
    security_groups  = [var.sg_ingest_id]
    assign_public_ip = var.assign_public_ip
  }
}
