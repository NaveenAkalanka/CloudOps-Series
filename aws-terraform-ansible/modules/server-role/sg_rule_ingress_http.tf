resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.this.id
  description       = "App HTTP"
  ip_protocol       = "tcp"
  from_port         = var.app_port
  to_port           = var.app_port
  cidr_ipv4         = "0.0.0.0/0"

  tags = merge(local.module_tags, {
    Name      = "${var.name}-in-http"
    Component = "sg-rule-http"
  })
}
