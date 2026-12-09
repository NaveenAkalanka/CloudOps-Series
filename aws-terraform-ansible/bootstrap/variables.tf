variable "region" {
  description = "AWS region (this account's home region)"
  type        = string
  default     = "ap-southeast-2"
}

variable "project" {
  description = "Short project name used in names and tags"
  type        = string
  default     = "cloudops-series"
}

variable "owner" {
  description = "Who owns these resources (tag value)"
  type        = string
  default     = "naveen"
}