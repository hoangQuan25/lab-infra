vpc_cidr             = "10.1.0.0/16"
availability_zones   = ["ap-northeast-1a", "ap-northeast-1c"]
public_subnet_cidrs  = ["10.1.1.0/24", "10.1.2.0/24"]
private_subnet_cidrs = ["10.1.11.0/24", "10.1.12.0/24"]

enable_custom_domain = true
route53_zone_id      = "Z056082130BVGVBQCDJEH"
frontend_domains     = ["my-bookmark.online", "www.my-bookmark.online"]
api_domain           = "api.my-bookmark.online"
cors_allowed_origins = ["https://my-bookmark.online", "https://www.my-bookmark.online"]

ecs_cpu               = 512
ecs_memory            = 1024
ecs_desired_count     = 2
ecs_capacity_provider = "FARGATE"

rds_instance_class          = "db.t4g.micro"
rds_multi_az                = false
rds_backup_retention_period = 1
rds_deletion_protection     = true
log_retention_days          = 30

create_oidc_provider = false
github_owner         = "hoangQuan25"
github_client_repo   = "lab-client"
github_server_repo   = "lab-server"
deploy_branch        = "master"

scheduler_notification_email = "quannguyen5691@gmail.com"
