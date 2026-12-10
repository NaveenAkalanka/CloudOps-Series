# Refactor record: old compute module -> server-role + server modules
moved {
  from = module.compute.aws_key_pair.this
  to   = module.role_web.aws_key_pair.this
}

moved {
  from = module.compute.aws_security_group.web
  to   = module.role_web.aws_security_group.this
}

moved {
  from = module.compute.aws_vpc_security_group_ingress_rule.http
  to   = module.role_web.aws_vpc_security_group_ingress_rule.http
}

moved {
  from = module.compute.aws_vpc_security_group_ingress_rule.ssh
  to   = module.role_web.aws_vpc_security_group_ingress_rule.ssh
}

moved {
  from = module.compute.aws_vpc_security_group_egress_rule.all
  to   = module.role_web.aws_vpc_security_group_egress_rule.all
}

moved {
  from = module.compute.aws_instance.web
  to   = module.server_web_1.aws_instance.this
}
