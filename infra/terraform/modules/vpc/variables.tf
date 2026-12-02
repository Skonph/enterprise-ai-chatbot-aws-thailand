variable "project_name" {
  type = string
}

variable "vpc_cidr" {
  type    = string
  default = "10.10.0.0/16"
}

variable "azs" {
  type    = list(string)
  default = ["ap-southeast-7a", "ap-southeast-7b"]
}

variable "my_ip_cidr" {
  type = string
}

variable "enable_nat_gateway" {
  type    = bool
  default = false
}

variable "aws_region" {
  type    = string
  default = "ap-southeast-7"
}
