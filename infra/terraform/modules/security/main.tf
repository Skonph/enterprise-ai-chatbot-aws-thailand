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
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "opensearch_password" {
  secret_id     = aws_secretsmanager_secret.opensearch_password.id
  secret_string = random_password.opensearch_master.result
}

resource "aws_secretsmanager_secret" "jwt_secret" {
  name                    = "${var.project_name}-jwt-secret"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "jwt_secret" {
  secret_id     = aws_secretsmanager_secret.jwt_secret.id
  secret_string = random_password.jwt_secret.result
}

resource "aws_secretsmanager_secret" "cloudflare_account_id" {
  name                    = "${var.project_name}-cf-account-id"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "cloudflare_account_id" {
  secret_id     = aws_secretsmanager_secret.cloudflare_account_id.id
  secret_string = var.cloudflare_account_id != "" ? var.cloudflare_account_id : "UNSET"
}

resource "aws_secretsmanager_secret" "cloudflare_api_token" {
  name                    = "${var.project_name}-cf-api-token"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "cloudflare_api_token" {
  secret_id     = aws_secretsmanager_secret.cloudflare_api_token.id
  secret_string = var.cloudflare_api_token != "" ? var.cloudflare_api_token : "UNSET"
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
        Effect = "Allow"
        Action = ["secretsmanager:GetSecretValue"]
        Resource = [
          aws_secretsmanager_secret.opensearch_password.arn,
          aws_secretsmanager_secret.jwt_secret.arn,
          aws_secretsmanager_secret.cloudflare_account_id.arn,
          aws_secretsmanager_secret.cloudflare_api_token.arn,
        ]
      }
    ]
  })
}

# AI Gateway Task Role: Bedrock (ap-southeast-7), S3 Audit Put, KMS
resource "aws_iam_role" "aigw_task" {
  name               = "${var.project_name}-aigw-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume.json
}

resource "aws_iam_role_policy" "aigw_task" {
  name = "${var.project_name}-aigw-policy"
  role = aws_iam_role.aigw_task.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "BedrockInRegionAndInferenceProfiles"
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream"
        ]
        Resource = [
          "arn:aws:bedrock:${var.aws_region}:${data.aws_caller_identity.current.account_id}:inference-profile/*",
          "arn:aws:bedrock:*::foundation-model/*"
        ]
      },
      {
        Sid      = "AuditS3AndKMS"
        Effect   = "Allow"
        Action   = ["s3:PutObject", "kms:GenerateDataKey", "kms:Encrypt", "kms:Decrypt"]
        Resource = ["*"]
      }
    ]
  })
}

# Chatbot UI Task Role: S3 KB Put/Get, DynamoDB, KMS
resource "aws_iam_role" "chatbot_task" {
  name               = "${var.project_name}-chatbot-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume.json
}

resource "aws_iam_role_policy" "chatbot_task" {
  name = "${var.project_name}-chatbot-policy"
  role = aws_iam_role.chatbot_task.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:Query",
          "kms:GenerateDataKey",
          "kms:Encrypt",
          "kms:Decrypt"
        ]
        Resource = ["*"]
      }
    ]
  })
}

# RAG Ingestor Task Role: SQS Poll/Delete, S3 Get, KMS
resource "aws_iam_role" "ingestor_task" {
  name               = "${var.project_name}-ingestor-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume.json
}

resource "aws_iam_role_policy" "ingestor_task" {
  name = "${var.project_name}-ingestor-policy"
  role = aws_iam_role.ingestor_task.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes",
          "s3:GetObject",
          "kms:Decrypt"
        ]
        Resource = ["*"]
      }
    ]
  })
}
