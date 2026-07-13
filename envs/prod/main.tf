module "network" {
  source = "../../modules/network"
  # uses defaults for vpc_cidr, public_subnets, private_subnets unless you override in tfvars
}

module "security" {
  source = "../../modules/security"
  vpc_id = module.network.vpc_id
}

module "efs" {
  source             = "../../modules/efs"
  private_subnet_ids = module.network.private_subnet_ids
  efs_sg_id          = module.security.efs_sg_id
}

module "rds" {
  source              = "../../modules/rds"
  private_subnet_ids  = module.network.private_subnet_ids
  db_username         = var.db_username
  db_password         = var.db_password
  rds_sg_id           = module.security.rds_sg_id
}

module "alb" {
  source            = "../../modules/alb"
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  alb_sg_id         = module.security.alb_sg_id
}

module "asg" {
  source                 = "../../modules/asg"
  ec2_sg_id              = module.security.ec2_sg_id
  instance_profile_name  = module.security.instance_profile_name
  efs_id                 = module.efs.id
  private_subnet_ids     = module.network.private_subnet_ids
  target_group_arn       = module.alb.target_group_arn
}

module "dns" {
  source        = "../../modules/dns"
  vpc_id        = module.network.vpc_id
  alb_dns_name  = module.alb.dns_name
  alb_zone_id   = module.alb.zone_id
  unique_suffix = var.unique_suffix
}