variable "project" {
  description = "Project name"
  type        = string
  default     = "my-bookmark"
}

variable "env" {
  description = "Environment name (dev or prod)"
  type        = string
}

variable "name_prefix" {
  description = "Resource name prefix ({project}-{env})"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for ALB"
  type        = list(string)
}

variable "ecs_subnet_ids" {
  description = "Subnet IDs for ECS tasks (public in dev, private in prod)"
  type        = list(string)
}

variable "assign_public_ip" {
  description = "Assign a public IP to ECS tasks (true in public subnets, false in private subnets)"
  type        = bool
  default     = true
}

variable "alb_security_group_id" {
  description = "ALB security group ID"
  type        = string
}

variable "ecs_security_group_id" {
  description = "ECS task security group ID"
  type        = string
}

variable "enable_custom_domain" {
  description = "Enable HTTPS listener with ACM certificate on ALB"
  type        = bool
  default     = false
}

variable "acm_certificate_arn" {
  description = "ACM certificate ARN in ap-northeast-1 for ALB"
  type        = string
  default     = null
}

variable "ecr_repository_url" {
  description = "ECR repository URL for backend image"
  type        = string
}

variable "image_tag" {
  description = "Initial container image tag"
  type        = string
  default     = "latest"
}

variable "app_port" {
  description = "Backend container port"
  type        = number
  default     = 8080
}

variable "health_check_grace_period_seconds" {
  description = "Seconds to ignore failing ALB health checks on newly instantiated ECS tasks"
  type        = number
  default     = 240
}

variable "cpu" {
  description = "Fargate task CPU units"
  type        = number
}

variable "memory" {
  description = "Fargate task memory in MiB"
  type        = number
}

variable "desired_count" {
  description = "Desired number of ECS tasks"
  type        = number
}

variable "capacity_provider" {
  description = "ECS capacity provider (FARGATE or FARGATE_SPOT)"
  type        = string
}

variable "container_insights" {
  description = "Enable ECS Container Insights"
  type        = bool
  default     = false
}

variable "log_group_name" {
  description = "CloudWatch Log Group name"
  type        = string
}

variable "db_secret_name" {
  description = "Secrets Manager secret name for DB credentials"
  type        = string
}

variable "db_secret_arn" {
  description = "Secrets Manager secret ARN for DB credentials"
  type        = string
}

variable "cognito_user_pool_id" {
  description = "Cognito User Pool ID"
  type        = string
}

variable "cognito_app_client_id" {
  description = "Cognito App Client ID"
  type        = string
}

variable "cors_allowed_origins" {
  description = "Allowed CORS origins for Spring Boot"
  type        = list(string)
}

variable "odpt_api_key" {
  description = "ODPT Center API Access Token (leave empty to manage secret value outside Terraform)"
  type        = string
  default     = ""
  sensitive   = true
}
