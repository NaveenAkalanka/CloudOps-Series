variable "name" {
  description = "Name prefix, for example cloudops-series-dev"
  type        = string
}

variable "vpc_id" {
  description = "VPC to place the security group in"
  type        = string
}

variable "subnet_id" {
  description = "Public subnet for the instance"
  type        = string
}

variable "instance_type" {
  description = "EC2 size. Limited to free tier eligible types."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = contains(["t3.micro", "t3.small"], var.instance_type)
    error_message = "Only free tier eligible t3.micro or t3.small are allowed."
  }
}

variable "admin_cidr" {
  description = "Your public IP as /32. Only this address can SSH in."
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && var.admin_cidr != "0.0.0.0/0"
    error_message = "admin_cidr must be a valid CIDR and must not be 0.0.0.0/0."
  }
}

variable "ssh_public_key" {
  description = "Contents of the SSH public key"
  type        = string
}

variable "app_port" {
  description = "Public HTTP port for the app"
  type        = number
  default     = 80
}

variable "root_volume_size" {
  description = "Root disk size in GiB (free tier covers 30 GiB total)"
  type        = number
  default     = 8
}
