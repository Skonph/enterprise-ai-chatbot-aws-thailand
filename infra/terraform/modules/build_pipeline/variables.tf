variable "project_name" {
  type = string
}

variable "aws_region" {
  type    = string
  default = "ap-southeast-7"
}

variable "kms_key_arn" {
  description = "Optional KMS CMK ARN for encrypting build_source S3 bucket and ECR repositories"
  type        = string
  default     = ""
}

variable "is_production" {
  type    = bool
  default = false
}
