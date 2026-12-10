variable "project" {
  description = "Project name"
  type        = string
  default     = "my-bookmark"
}

variable "env" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "aws_region" {
  description = "Primary AWS region"
  type        = string
  default     = "ap-northeast-1"
}

variable "vpc_cidr" {
  type = string
}

variable "availability_zones" {
  type = list(string)
}

variable "public_subnet_cidrs" {
  type = list(string)
}

variable "private_subnet_cidrs" {
  type = list(string)
}

variable "enable_custom_domain" {
  description = "Enable Route 53 + ACM custom domain (requires route53_zone_id)"
  type        = bool
  default     = false
}

variable "route53_zone_id" {
  type    = string
  default = null
}

variable "frontend_domains" {
  type    = list(string)
  default = []
}

variable "api_domain" {
  type    = string
  default = null
}

variable "cors_allowed_origins" {
  type = list(string)
}

variable "ecs_cpu" {
  type = number
}

variable "ecs_memory" {
  type = number
}

variable "ecs_desired_count" {
  type = number
}

variable "ecs_capacity_provider" {
  type = string
}

variable "rds_instance_class" {
  type = string
}

variable "rds_multi_az" {
  type = bool
}

variable "rds_backup_retention_period" {
  type = number
}

variable "rds_deletion_protection" {
  type = bool
}

variable "log_retention_days" {
  type = number
}

variable "create_oidc_provider" {
  type    = bool
  default = false
}

variable "github_owner" {
  type = string
}

variable "github_client_repo" {
  type    = string
  default = "lab-client"
}

variable "github_server_repo" {
  type    = string
  default = "lab-server"
}

variable "deploy_branch" {
  type = string
}

variable "bastion_instance_type" {
  description = "EC2 instance type for bastion host"
  type        = string
  default     = "t3.micro"
}

variable "scheduler_notification_email" {
  description = "Email address for scheduler error notifications"
  type        = string
  default     = ""
}

variable "odpt_api_key" {
  description = "ODPT Center API Access Token (set via TF_VAR_odpt_api_key or manage secret value in AWS Secrets Manager)"
  type        = string
  default     = ""
  sensitive   = true
}
