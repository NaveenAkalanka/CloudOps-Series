terraform {
  backend "s3" {
    key          = "aws-terraform-ansible/prod/terraform.tfstate"
    region       = "ap-southeast-2"
    encrypt      = true
    use_lockfile = true
  }
}
