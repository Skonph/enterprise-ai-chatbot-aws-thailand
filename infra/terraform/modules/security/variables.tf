variable "project_name" {
  type = string
}

variable "aws_region" {
  type    = string
  default = "ap-southeast-7"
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
