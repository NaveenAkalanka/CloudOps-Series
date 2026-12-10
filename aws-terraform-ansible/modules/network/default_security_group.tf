# Lock down the default security group so nothing uses it by accident
resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.module_tags, {
    Name      = "${var.name}-default-locked"
    Component = "default-sg-locked"
  })
}
