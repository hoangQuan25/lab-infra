output "cognito_user_pool_id" {
  value = module.cognito.user_pool_id
}

output "cognito_app_client_id" {
  value = module.cognito.app_client_id
}

output "frontend_bucket_name" {
  value = module.frontend.bucket_name
}

output "cloudfront_distribution_id" {
  value = module.frontend.cloudfront_distribution_id
}

output "cloudfront_domain_name" {
  value = module.frontend.cloudfront_domain_name
}

output "alb_dns_name" {
  value = module.ecs.alb_dns_name
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "github_deploy_role_arn" {
  value = module.cicd_oidc.deploy_role_arn
}

output "bastion_instance_id" {
  value = module.bastion.instance_id
}

output "rds_address" {
  value = module.rds.db_address
}

output "odpt_secret_name" {
  value = module.ecs.odpt_secret_name
}
