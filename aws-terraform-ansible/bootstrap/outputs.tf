output "state_bucket" {
  description = "Name of the remote state bucket"
  value       = aws_s3_bucket.state.bucket
}
