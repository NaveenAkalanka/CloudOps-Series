variable "region" {
  type    = string
  default = "ap-southeast-2"
}

variable "project" {
  type    = string
  default = "cloudops-series"
}

variable "owner" {
  type    = string
  default = "naveen"
}

variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "vpc_cidr" {
  type = string
}

variable "public_subnet_cidr" {
  type = string
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

# Set with: export TF_VAR_admin_cidr="$(curl -s https://checkip.amazonaws.com)/32"
variable "admin_cidr" {
  type = string
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/cloudops-series.pub"
}
