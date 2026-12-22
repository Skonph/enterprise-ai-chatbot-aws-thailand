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

variable "chatbot_task_role_arn" {
  type = string
}

variable "ingestor_task_role_arn" {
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

variable "kb_bucket_name" {
  type = string
}

variable "audit_bucket_name" {
  type = string
}

variable "sqs_queue_url" {
  type = string
}

variable "dynamodb_table_name" {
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

variable "alb_certificate_arn" {
  description = "ACM TLS certificate ARN for HTTPS 443 listener (empty string keeps HTTP-only mvp-demo)"
  type        = string
  default     = ""
}

variable "app_env" {
  type    = string
  default = "development"
}

variable "auth_mode" {
  type    = string
  default = "demo"
}

variable "ai_gateway_virtual_key" {
  description = "Optional virtual API key (tgw_live_...) for chatbot-ui & rag-ingestor calls to thai-ai-gateway"
  type        = string
  default     = ""
  sensitive   = true
}

variable "ai_gateway_admin_key" {
  description = "Optional X-Admin-Key for security-auditor /api/audit traffic-log queries"
  type        = string
  default     = ""
  sensitive   = true
}
