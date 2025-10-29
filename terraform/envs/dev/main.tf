locals {
  name = "${var.project}-${var.environment}"
}

module "vpc" {
  source = "../../modules/vpc"
  name   = local.name
  cidr   = var.cidr
  azs    = var.azs
}

module "ecr" {
  source       = "../../modules/ecr"
  repo_name    = var.ecr_repo_name
  scan_on_push = true
}

module "ecs_cluster" {
  source          = "../../modules/ecs-cluster"
  name            = local.name
  vpc_id          = module.vpc.vpc_id
  private_subnets = module.vpc.private_subnets

  desired_capacity = 2
  min_size         = 2
  max_size         = 4
}

module "alb" {
  source            = "../../modules/alb"
  name              = local.name
  vpc_id            = module.vpc.vpc_id
  public_subnets    = module.vpc.public_subnets
  health_check_path = "/health"
}

module "docdb" {
  source          = "../../modules/docdb"
  name            = local.name
  vpc_id          = module.vpc.vpc_id
  private_subnets = module.vpc.private_subnets
  username        = var.docdb_username
  password        = var.docdb_password
  allowed_sg_ids  = [module.ecs_cluster.ecs_instances_sg_id]
}

module "ecs_service" {
  source        = "../../modules/ecs-service"
  name          = local.name
  cluster_arn   = module.ecs_cluster.cluster_arn
  cluster_name  = module.ecs_cluster.cluster_name
  desired_count = 2

  container_port = var.app_port
  image          = "${module.ecr.repository_url}:${var.image_tag}"

  target_group_arn                = module.alb.target_group_arn
  vpc_id                          = module.vpc.vpc_id
  subnets                         = module.vpc.private_subnets
  ecs_service_sg_ingress_from_alb = module.alb.alb_sg_id

  env = [
    { name = "APP_ENV", value = var.environment },
    { name = "PORT", value = tostring(var.app_port) },
    { name = "MONGODB_URI", value = module.docdb.mongodb_uri }
  ]
}

