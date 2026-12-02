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
