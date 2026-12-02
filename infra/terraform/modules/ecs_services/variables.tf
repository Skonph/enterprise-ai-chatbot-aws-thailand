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
  default = "apac.amazon.nova-lite-v1:0"
}

variable "cloudflare_model_id" {
  type    = string
  default = "@cf/meta/llama-3.1-8b-instruct"
}
