variable "name" {
  description = "Name prefix, for example cloudops-series-dev"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid CIDR, for example 10.10.0.0/16."
  }
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet, inside vpc_cidr"
  type        = string
}
