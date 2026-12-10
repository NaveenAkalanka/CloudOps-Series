resource "aws_instance" "this" {
  ami                         = data.aws_ssm_parameter.ubuntu.value
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = var.security_group_ids
  key_name                    = var.key_name
  associate_public_ip_address = true
  monitoring                  = false # detailed monitoring costs extra

  credit_specification {
    cpu_credits = "standard" # "unlimited" can bill for extra CPU
  }

  metadata_options {
    http_tokens   = "required" # IMDSv2 only
    http_endpoint = "enabled"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    encrypted             = true
    delete_on_termination = true
    tags = merge(local.module_tags, {
      Name      = "${var.name}-root"
      Component = "ebs-root"
    })
  }

  tags = merge(local.module_tags, {
    Name      = var.name
    Component = "instance"
    Role      = var.role
  })

  lifecycle {
    # A new Ubuntu AMI should not replace a running server on the next apply
    ignore_changes = [ami]
  }
}
