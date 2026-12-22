variable "project_name" {
  type = string
}

variable "aws_region" {
  type    = string
  default = "ap-southeast-7"
}

variable "is_production" {
  description = "Enable production hardening (30-day secret recovery window, etc.)"
  type        = bool
  default     = false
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
  description = "Optional virtual API key (tgw_live_...) stored in KMS-encrypted Secrets Manager"
  type        = string
  default     = ""
  sensitive   = true
}

variable "ai_gateway_admin_key" {
  description = "Optional X-Admin-Key stored in KMS-encrypted Secrets Manager"
  type        = string
  default     = ""
  sensitive   = true
}
