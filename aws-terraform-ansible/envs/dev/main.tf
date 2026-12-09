locals {
  name = "${var.project}-${var.environment}"
}

module "network" {
  source             = "../../modules/network"
  name               = local.name
  vpc_cidr           = var.vpc_cidr
  public_subnet_cidr = var.public_subnet_cidr
}

module "compute" {
  source         = "../../modules/compute"
  name           = local.name
  vpc_id         = module.network.vpc_id
  subnet_id      = module.network.public_subnet_id
  instance_type  = var.instance_type
  admin_cidr     = var.admin_cidr
  ssh_public_key = file(pathexpand(var.ssh_public_key_path))
}
