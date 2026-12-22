variable "project_name" {
  description = "Short prefix for all AWS resources (keep <= 20 chars)"
  type        = string
  default     = "enterprise-ai-mvp"
}

variable "aws_region" {
  description = "AWS region (Thailand / Bangkok)"
  type        = string
  default     = "ap-southeast-7"
}

variable "my_ip_cidr" {
  description = "Your public IP/32 CIDR allowed to access the demo ALB (e.g. 203.0.113.10/32)"
  type        = string
}

variable "enable_nat_gateway" {
  description = "Set false in MVP demo to save ~$65/mo; set true to isolate ECS tasks inside private subnets"
  type        = bool
  default     = false
}

variable "opensearch_instance_type" {
  description = "OpenSearch instance type in ap-southeast-7"
  type        = string
  default     = "t3.small.search"
}

variable "bedrock_model_id" {
  description = "Tier-1 Amazon Bedrock model ID in ap-southeast-7"
  type        = string
  default     = "amazon.nova-lite-v1:0"
}

variable "cloudflare_account_id" {
  description = "Optional Cloudflare Account ID for live Tier-2 Workers AI routing (leave empty to use simulated fallback)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "cloudflare_api_token" {
  description = "Optional Cloudflare API Token for live Tier-2 Workers AI routing (leave empty to use simulated fallback)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "cloudflare_model_id" {
  description = "Cloudflare Workers AI model ID"
  type        = string
  default     = "@cf/meta/llama-3.1-8b-instruct"
}

variable "ai_gateway_image" {
  description = "Canonical sovereign AI gateway container image (Cosign-signed GHCR release)"
  type        = string
  default     = "ghcr.io/skonph/thai-ai-gateway:1.4.1"
}

variable "alb_internal" {
  description = "Set true for internal Direct Connect/VPN ALB in production"
  type        = bool
  default     = false
}

variable "alb_certificate_arn" {
  description = "Optional ACM TLS certificate ARN for HTTPS 443 listener + HTTP->HTTPS redirect"
  type        = string
  default     = ""
}
