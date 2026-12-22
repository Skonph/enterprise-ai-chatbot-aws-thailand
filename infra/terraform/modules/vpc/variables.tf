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

variable "map_public_ip_on_launch" {
  description = "Disable in prod-thailand (EC-F-07 / AVD-AWS-0164); true in mvp-demo without NAT"
  type        = bool
  default     = true
}

variable "restrict_sg_egress" {
  description = "Restrict SG egress CIDR to vpc_cidr in prod-thailand (EC-F-07 / AVD-AWS-0104)"
  type        = bool
  default     = false
}
