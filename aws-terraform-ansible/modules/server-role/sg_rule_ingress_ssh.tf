resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.this.id
  description       = "SSH from admin IP"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.admin_cidr

  tags = merge(local.module_tags, {
    Name      = "${var.name}-in-ssh"
    Component = "sg-rule-ssh"
  })
}
