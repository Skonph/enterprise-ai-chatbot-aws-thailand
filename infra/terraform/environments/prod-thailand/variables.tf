variable "project_name" {
  description = "Short prefix for all production AWS resources (keep <= 20 chars)"
  type        = string
  default     = "ent-ai-prod-th"
}

variable "aws_region" {
  description = "AWS region (Thailand / Bangkok)"
  type        = string
  default     = "ap-southeast-7"
}

variable "my_ip_cidr" {
  description = "Corporate VPN / Direct Connect CIDR permitted on internal ALB"
  type        = string
  default     = "10.0.0.0/8"
}

variable "alb_certificate_arn" {
  description = "ACM TLS 1.3 certificate ARN in ap-southeast-7"
  type        = string
}

variable "opensearch_instance_type" {
  type    = string
  default = "m6g.large.search"
}

variable "opensearch_az_count" {
  type    = number
  default = 2
}

variable "bedrock_model_id" {
  description = "Thailand-local Amazon Bedrock model ID (no apac.* / global.* cross-region profiles)"
  type        = string
  default     = "amazon.nova-lite-v1:0"
}

variable "cloudflare_model_id" {
  type    = string
  default = "@cf/meta/llama-3.1-8b-instruct"
}

variable "ai_gateway_image" {
  description = "Canonical signed thai-ai-gateway image (prefer pinning @sha256:... digest in prod tfvars)"
  type        = string
  default     = "ghcr.io/skonph/thai-ai-gateway:1.4.1"
}

variable "chatbot_ui_image_tag" {
  type    = string
  default = "v1.4.1"
}

variable "rag_ingestor_image_tag" {
  type    = string
  default = "v1.4.1"
}

variable "audit_retention_days" {
  description = "CCA B.E. 2560 Sec. 26 minimum >= 90 days"
  type        = number
  default     = 90
  validation {
    condition     = var.audit_retention_days >= 90
    error_message = "audit_retention_days must be >= 90 days for Thailand CCA B.E. 2560 Sec. 26."
  }
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days (>= 90 days for CCA Sec. 26)"
  type        = number
  default     = 90
  validation {
    condition     = var.log_retention_days >= 90
    error_message = "log_retention_days must be >= 90 days for Thailand CCA B.E. 2560 Sec. 26."
  }
}

variable "entra_tenant_id" {
  type = string
}

variable "entra_client_id" {
  type = string
}

variable "cloudflare_account_id" {
  type      = string
  default   = ""
  sensitive = true
}

variable "cloudflare_api_token" {
  type      = string
  default   = ""
  sensitive = true
}

variable "ai_gateway_virtual_key" {
  type      = string
  default   = ""
  sensitive = true
}

variable "ai_gateway_admin_key" {
  type      = string
  default   = ""
  sensitive = true
}
