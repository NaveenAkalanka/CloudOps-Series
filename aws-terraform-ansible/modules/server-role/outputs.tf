output "security_group_id" {
  description = "Security group for servers in this role"
  value       = aws_security_group.this.id
}

output "key_name" {
  description = "SSH key pair name for servers in this role"
  value       = aws_key_pair.this.key_name
}
