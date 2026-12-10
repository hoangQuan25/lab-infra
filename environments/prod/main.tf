locals {
  name_prefix = "${var.project}-${var.env}"
}

module "networking" {
  source = "../../modules/networking"

  name_prefix          = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  enable_nat_gateway   = true
}

module "dns" {
  source = "../../modules/dns"

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }

  name_prefix          = local.name_prefix
  enable_custom_domain = var.enable_custom_domain
  route53_zone_id      = var.route53_zone_id
  frontend_domains     = var.frontend_domains
  api_domain           = var.api_domain
}

module "ecr" {
  source = "../../modules/ecr"

  name_prefix  = local.name_prefix
  force_delete = false
}

module "monitoring" {
  source = "../../modules/monitoring"

  name_prefix       = local.name_prefix
  retention_in_days = var.log_retention_days
}

module "cognito" {
  source = "../../modules/cognito"

  name_prefix         = local.name_prefix
  deletion_protection = true
}

module "rds" {
  source = "../../modules/rds"

  project                 = var.project
  env                     = var.env
  name_prefix             = local.name_prefix
  private_subnet_ids      = module.networking.private_subnet_ids
  rds_security_group_id   = module.networking.rds_security_group_id
  instance_class          = var.rds_instance_class
  multi_az                = var.rds_multi_az
  backup_retention_period = var.rds_backup_retention_period
  deletion_protection     = var.rds_deletion_protection
}

module "frontend" {
  source = "../../modules/frontend"

  name_prefix          = local.name_prefix
  enable_custom_domain = var.enable_custom_domain
  frontend_domains     = var.frontend_domains
  acm_certificate_arn  = module.dns.cloudfront_certificate_arn
  force_destroy        = false
}

module "ecs" {
  source = "../../modules/ecs"

  project               = var.project
  env                   = var.env
  name_prefix           = local.name_prefix
  aws_region            = var.aws_region
  vpc_id                = module.networking.vpc_id
  public_subnet_ids     = module.networking.public_subnet_ids
  ecs_subnet_ids        = module.networking.private_subnet_ids
  assign_public_ip      = false
  alb_security_group_id = module.networking.alb_security_group_id
  ecs_security_group_id = module.networking.ecs_security_group_id
  enable_custom_domain  = var.enable_custom_domain
  acm_certificate_arn   = module.dns.alb_certificate_arn
  ecr_repository_url    = module.ecr.repository_url
  cpu                   = var.ecs_cpu
  memory                = var.ecs_memory
  desired_count         = var.ecs_desired_count
  capacity_provider     = var.ecs_capacity_provider
  container_insights    = true
  log_group_name        = module.monitoring.log_group_name
  db_secret_name        = module.rds.db_secret_name
  db_secret_arn         = module.rds.db_secret_arn
  cognito_user_pool_id  = module.cognito.user_pool_id
  cognito_app_client_id = module.cognito.app_client_id
  cors_allowed_origins  = var.cors_allowed_origins
  odpt_api_key          = var.odpt_api_key

  depends_on = [module.networking]
}

module "bastion" {
  source = "../../modules/bastion"

  name_prefix         = local.name_prefix
  subnet_id           = module.networking.private_subnet_ids[0]
  security_group_id   = module.networking.bastion_security_group_id
  associate_public_ip = false
  instance_type       = var.bastion_instance_type

  depends_on = [module.networking]
}

module "cicd_oidc" {
  source = "../../modules/cicd-oidc"

  env                         = var.env
  name_prefix                 = local.name_prefix
  create_oidc_provider        = var.create_oidc_provider
  github_owner                = var.github_owner
  github_client_repo          = var.github_client_repo
  github_server_repo          = var.github_server_repo
  deploy_branch               = var.deploy_branch
  ecr_repository_arn          = module.ecr.repository_arn
  ecs_task_execution_role_arn = module.ecs.ecs_task_execution_role_arn
  ecs_task_role_arn           = module.ecs.ecs_task_role_arn
  frontend_bucket_arn         = module.frontend.bucket_arn
  cloudfront_distribution_arn = module.frontend.cloudfront_distribution_arn
}

module "scheduler" {
  source = "../../modules/scheduler"

  name_prefix               = local.name_prefix
  ecs_cluster_name          = module.ecs.ecs_cluster_name
  ecs_service_name          = module.ecs.ecs_service_name
  ecs_service_arn           = module.ecs.ecs_service_arn
  rds_instance_id           = module.rds.db_instance_id
  rds_instance_arn          = module.rds.db_instance_arn
  bastion_instance_id       = module.bastion.instance_id
  bastion_instance_arn      = module.bastion.instance_arn
  start_desired_count       = var.ecs_desired_count
  enable_start_schedule     = true
  start_schedule_expression = "cron(30 8 * * ? *)"
  schedule_timezone         = "Asia/Tokyo"
  log_retention_days        = var.log_retention_days
  notification_email        = var.scheduler_notification_email
}

resource "aws_route53_record" "frontend" {
  for_each = var.enable_custom_domain ? toset(var.frontend_domains) : toset([])

  zone_id = var.route53_zone_id
  name    = each.value
  type    = "A"

  alias {
    name                   = module.frontend.cloudfront_domain_name
    zone_id                = module.frontend.cloudfront_hosted_zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "api" {
  count = var.enable_custom_domain ? 1 : 0

  zone_id = var.route53_zone_id
  name    = var.api_domain
  type    = "A"

  alias {
    name                   = module.ecs.alb_dns_name
    zone_id                = module.ecs.alb_zone_id
    evaluate_target_health = true
  }
}
