# Web server 1: points at the existing network and web role
module "server_web_1" {
  source             = "../../modules/server"
  name               = "${local.name}-web-1"
  role               = "web"
  subnet_id          = module.network.public_subnet_id
  security_group_ids = [module.role_web.security_group_id]
  key_name           = module.role_web.key_name
  instance_type      = var.instance_type
}
