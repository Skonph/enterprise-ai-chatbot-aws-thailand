variable "project_name" {
  type = string
}

variable "aws_region" {
  type    = string
  default = "ap-southeast-7"
}

variable "kms_key_arn" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "sg_opensearch_id" {
  type = string
}

variable "opensearch_username" {
  type    = string
  default = "admin"
}

variable "opensearch_password" {
  type      = string
  sensitive = true
}

variable "opensearch_instance_type" {
  type    = string
  default = "t3.small.search"
}

variable "is_production" {
  description = "Enable S3 Object Lock (COMPLIANCE), disable force_destroy, and enforce CCA Sec. 26 retention"
  type        = bool
  default     = false
}

variable "audit_retention_days" {
  description = "Minimum audit log retention in days (Thailand CCA B.E. 2560 Sec. 26 requires >= 90 days)"
  type        = number
  default     = 90
}

variable "opensearch_instance_count" {
  type    = number
  default = 1
}

variable "opensearch_zone_awareness" {
  type    = bool
  default = false
}
