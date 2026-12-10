resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "HTTP from anywhere, SSH from admin IP only"
  vpc_id      = var.vpc_id

  tags = merge(local.module_tags, {
    Name      = "${var.name}-sg"
    Component = "security-group"
  })
}
