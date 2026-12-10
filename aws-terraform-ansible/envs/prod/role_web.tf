# Firewall and SSH access shared by every web server
module "role_web" {
  source         = "../../modules/server-role"
  name           = "${local.name}-web"
  vpc_id         = module.network.vpc_id
  key_name       = "${local.name}-key"
  ssh_public_key = file(pathexpand(var.ssh_public_key_path))
  admin_cidr     = var.admin_cidr
}
