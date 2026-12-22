data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "kms_policy" {
  statement {
    sid       = "EnableRootAccountPermissions"
    effect    = "Allow"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }

  statement {
    sid    = "AllowRegionalServicesUseOfKey"
    effect = "Allow"
    actions = [
      "kms:Encrypt*",
      "kms:Decrypt*",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:Describe*",
      "kms:CreateGrant"
    ]
    resources = ["*"]
    principals {
      type = "Service"
      identifiers = [
        "logs.${var.aws_region}.amazonaws.com",
        "s3.amazonaws.com",
        "sqs.amazonaws.com",
        "es.amazonaws.com",
        "dynamodb.amazonaws.com"
      ]
    }
  }
}

resource "aws_kms_key" "main" {
  description             = "${var.project_name} Thailand CMK (${var.aws_region})"
  deletion_window_in_days = 7
  enable_key_rotation     = true
  policy                  = data.aws_iam_policy_document.kms_policy.json
}

resource "aws_kms_alias" "main" {
  name          = "alias/${var.project_name}-cmk"
  target_key_id = aws_kms_key.main.key_id
}

resource "random_password" "opensearch_master" {
  length           = 20
  special          = true
  min_upper        = 2
  min_lower        = 2
  min_numeric      = 2
  min_special      = 2
  override_special = "!@#%^&*()-_=+"
}

resource "random_password" "jwt_secret" {
  length  = 40
  special = false
}

resource "aws_secretsmanager_secret" "opensearch_password" {
  name                    = "${var.project_name}-opensearch-password"
  kms_key_id              = aws_kms_key.main.arn
  recovery_window_in_days = var.is_production ? 30 : 0
}

resource "aws_secretsmanager_secret_version" "opensearch_password" {
  secret_id     = aws_secretsmanager_secret.opensearch_password.id
  secret_string = random_password.opensearch_master.result
}

resource "aws_secretsmanager_secret" "jwt_secret" {
  name                    = "${var.project_name}-jwt-secret"
  kms_key_id              = aws_kms_key.main.arn
  recovery_window_in_days = var.is_production ? 30 : 0
}

resource "aws_secretsmanager_secret_version" "jwt_secret" {
  secret_id     = aws_secretsmanager_secret.jwt_secret.id
  secret_string = random_password.jwt_secret.result
}

resource "aws_secretsmanager_secret" "cloudflare_account_id" {
  name                    = "${var.project_name}-cf-account-id"
  kms_key_id              = aws_kms_key.main.arn
  recovery_window_in_days = var.is_production ? 30 : 0
}

resource "aws_secretsmanager_secret_version" "cloudflare_account_id" {
  secret_id     = aws_secretsmanager_secret.cloudflare_account_id.id
  secret_string = var.cloudflare_account_id != "" ? var.cloudflare_account_id : "UNSET"
}

resource "aws_secretsmanager_secret" "cloudflare_api_token" {
  name                    = "${var.project_name}-cf-api-token"
  kms_key_id              = aws_kms_key.main.arn
  recovery_window_in_days = var.is_production ? 30 : 0
}

resource "aws_secretsmanager_secret_version" "cloudflare_api_token" {
  secret_id     = aws_secretsmanager_secret.cloudflare_api_token.id
  secret_string = var.cloudflare_api_token != "" ? var.cloudflare_api_token : "UNSET"
}

resource "random_password" "ai_gateway_virtual_key" {
  length  = 32
  special = false
}

resource "random_password" "ai_gateway_admin_key" {
  length  = 40
  special = false
}

resource "aws_secretsmanager_secret" "ai_gateway_virtual_key" {
  name                    = "${var.project_name}-aigw-virtual-key"
  kms_key_id              = aws_kms_key.main.arn
  recovery_window_in_days = var.is_production ? 30 : 0
}

resource "aws_secretsmanager_secret_version" "ai_gateway_virtual_key" {
  secret_id     = aws_secretsmanager_secret.ai_gateway_virtual_key.id
  secret_string = var.ai_gateway_virtual_key != "" ? var.ai_gateway_virtual_key : "tgw_live_${random_password.ai_gateway_virtual_key.result}"
}

resource "aws_secretsmanager_secret" "ai_gateway_admin_key" {
  name                    = "${var.project_name}-aigw-admin-key"
  kms_key_id              = aws_kms_key.main.arn
  recovery_window_in_days = var.is_production ? 30 : 0
}

resource "aws_secretsmanager_secret_version" "ai_gateway_admin_key" {
  secret_id     = aws_secretsmanager_secret.ai_gateway_admin_key.id
  secret_string = var.ai_gateway_admin_key != "" ? var.ai_gateway_admin_key : random_password.ai_gateway_admin_key.result
}

# IAM AssumeRole Policy for ECS Tasks
data "aws_iam_policy_document" "ecs_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ecs_execution" {
  name               = "${var.project_name}-ecs-exec-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume.json
}

resource "aws_iam_role_policy_attachment" "ecs_exec_managed" {
  role       = aws_iam_role.ecs_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "ecs_exec_secrets" {
  name = "${var.project_name}-ecs-exec-secrets"
  role = aws_iam_role.ecs_execution.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ReadProjectSecrets"
        Effect = "Allow"
        Action = ["secretsmanager:GetSecretValue"]
        Resource = [
          aws_secretsmanager_secret.opensearch_password.arn,
          aws_secretsmanager_secret.jwt_secret.arn,
          aws_secretsmanager_secret.cloudflare_account_id.arn,
          aws_secretsmanager_secret.cloudflare_api_token.arn,
          aws_secretsmanager_secret.ai_gateway_virtual_key.arn,
          aws_secretsmanager_secret.ai_gateway_admin_key.arn,
        ]
      },
      {
        Sid      = "DecryptProjectSecretsCMK"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = [aws_kms_key.main.arn]
      }
    ]
  })
}

# Scoped task inline policies are attached inside modules/ecs_services where exact
# S3, DynamoDB, SQS, and KMS resource ARNs are known (avoids Resource = ["*"] & TF cycles).
resource "aws_iam_role" "aigw_task" {
  name               = "${var.project_name}-aigw-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume.json
}

resource "aws_iam_role" "chatbot_task" {
  name               = "${var.project_name}-chatbot-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume.json
}

resource "aws_iam_role" "ingestor_task" {
  name               = "${var.project_name}-ingestor-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume.json
}
