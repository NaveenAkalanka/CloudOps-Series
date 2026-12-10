variable "name" {
  description = "Server name, for example cloudops-series-dev-web-1"
  type        = string
}

variable "role" {
  description = "Role tag Ansible uses to find this server, for example web"
  type        = string
}

variable "subnet_id" {
  description = "Subnet to launch into"
  type        = string
}

variable "security_group_ids" {
  description = "Security groups from the server role"
  type        = list(string)
}

variable "key_name" {
  description = "SSH key pair name from the server role"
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

variable "root_volume_size" {
  description = "Root disk size in GiB (free tier covers 30 GiB total)"
  type        = number
  default     = 8
}
