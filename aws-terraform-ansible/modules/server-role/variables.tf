variable "name" {
  description = "Role name prefix, for example cloudops-series-dev-web"
  type        = string
}

variable "vpc_id" {
  description = "VPC the security group belongs to"
  type        = string
}

variable "key_name" {
  description = "Name for the SSH key pair"
  type        = string
}

variable "ssh_public_key" {
  description = "Contents of the SSH public key"
  type        = string
}

variable "admin_cidr" {
  description = "Your public IP as /32. Only this address can SSH in."
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && var.admin_cidr != "0.0.0.0/0"
    error_message = "admin_cidr must be a valid CIDR and must not be 0.0.0.0/0."
  }
}

variable "app_port" {
  description = "Public HTTP port for the app"
  type        = number
  default     = 80
}
