resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.this.id
  description       = "Outbound for package installs"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"

  tags = merge(local.module_tags, {
    Name      = "${var.name}-out-all"
    Component = "sg-rule-egress"
  })
}
