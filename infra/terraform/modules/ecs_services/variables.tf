variable "project_name" {
  type = string
}

variable "aws_region" {
  type    = string
  default = "ap-southeast-7"
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "ecs_subnet_ids" {
  type = list(string)
}

variable "assign_public_ip" {
  type    = bool
  default = true
}

variable "sg_alb_id" {
  type = string
}

variable "sg_app_id" {
  type = string
}

variable "sg_aigw_id" {
  type = string
}

variable "sg_ingest_id" {
  type = string
}

variable "ecs_execution_role_arn" {
  type = string
}

variable "aigw_task_role_arn" {
  type = string
}

variable "aigw_task_role_name" {
  type = string
}

variable "chatbot_task_role_arn" {
  type = string
}

variable "chatbot_task_role_name" {
  type = string
}

variable "ingestor_task_role_arn" {
  type = string
}

variable "ingestor_task_role_name" {
  type = string
}

variable "kms_key_arn" {
  type = string
}

variable "ecr_ai_gateway_url" {
  type = string
}

variable "ecr_chatbot_ui_url" {
  type = string
}

variable "ecr_rag_ingestor_url" {
  type = string
}

variable "chatbot_ui_image_tag" {
  description = "Immutable version tag (or @sha256:... digest suffix) for chatbot-ui"
  type        = string
  default     = "v1.4.1"
}

variable "rag_ingestor_image_tag" {
  description = "Immutable version tag (or @sha256:... digest suffix) for rag-ingestor"
  type        = string
  default     = "v1.4.1"
}

variable "kb_bucket_name" {
  type = string
}

variable "kb_bucket_arn" {
  type = string
}

variable "audit_bucket_name" {
  type = string
}

variable "audit_bucket_arn" {
  type = string
}

variable "sqs_queue_url" {
  type = string
}

variable "sqs_queue_arn" {
  type = string
}

variable "dynamodb_table_name" {
  type = string
}

variable "dynamodb_table_arn" {
  type = string
}

variable "opensearch_endpoint" {
  type = string
}

variable "opensearch_username" {
  type    = string
  default = "admin"
}

variable "opensearch_password_secret_arn" {
  type = string
}

variable "jwt_secret_arn" {
  type = string
}

variable "cloudflare_account_id_secret_arn" {
  type = string
}

variable "cloudflare_api_token_secret_arn" {
  type = string
}

variable "ai_gateway_virtual_key_secret_arn" {
  description = "Secrets Manager ARN holding AI_GATEWAY_VIRTUAL_KEY (EC-F-01)"
  type        = string
}

variable "ai_gateway_admin_key_secret_arn" {
  description = "Secrets Manager ARN holding AI_GATEWAY_ADMIN_KEY (EC-F-01)"
  type        = string
}

variable "bedrock_model_id" {
  type    = string
  default = "amazon.nova-lite-v1:0"
}

variable "cloudflare_model_id" {
  type    = string
  default = "@cf/meta/llama-3.1-8b-instruct"
}

variable "ai_gateway_image" {
  description = "Canonical sovereign AI gateway container image (Cosign-signed GHCR release)"
  type        = string
  default     = "ghcr.io/skonph/thai-ai-gateway:1.4.1"
}

variable "alb_internal" {
  description = "Set true in prod-thailand behind Direct Connect/VPN; false for IP-restricted mvp-demo"
  type        = bool
  default     = false
}

variable "require_https" {
  description = "Force HTTP->HTTPS 301 redirect + HTTPS 443 TLS 1.3 listener (true in prod-thailand)"
  type        = bool
  default     = false
}

variable "alb_certificate_arn" {
  description = "ACM TLS certificate ARN for HTTPS 443 listener (empty string keeps HTTP-only mvp-demo)"
  type        = string
  default     = ""
}

variable "log_retention_days" {
  description = "CloudWatch log retention days (7 for mvp-demo; >= 90 for prod-thailand CCA Sec. 26)"
  type        = number
  default     = 7
}

variable "app_env" {
  type    = string
  default = "development"
}

variable "auth_mode" {
  type    = string
  default = "demo"
}

variable "entra_tenant_id" {
  description = "Microsoft Entra ID tenant ID (required when auth_mode=oidc)"
  type        = string
  default     = ""
}

variable "entra_client_id" {
  description = "Microsoft Entra ID application/audience client ID (required when auth_mode=oidc)"
  type        = string
  default     = ""
}
