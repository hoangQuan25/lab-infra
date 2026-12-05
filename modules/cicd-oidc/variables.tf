variable "env" {
  description = "Environment name (dev or prod)"
  type        = string
}

variable "name_prefix" {
  description = "Resource name prefix ({project}-{env})"
  type        = string
}

variable "create_oidc_provider" {
  description = "Create GitHub Actions OIDC provider (set true in only one environment per AWS account)"
  type        = bool
  default     = false
}

variable "github_owner" {
  description = "GitHub username or organization"
  type        = string
}

variable "github_client_repo" {
  description = "Frontend repository name"
  type        = string
  default     = "lab-client"
}

variable "github_server_repo" {
  description = "Backend repository name"
  type        = string
  default     = "lab-server"
}

variable "deploy_branch" {
  description = "Git branch allowed to assume this deploy role"
  type        = string
}

variable "ecr_repository_arn" {
  description = "ECR repository ARN"
  type        = string
}

variable "ecs_task_execution_role_arn" {
  description = "ECS task execution role ARN"
  type        = string
}

variable "ecs_task_role_arn" {
  description = "ECS task role ARN"
  type        = string
}

variable "frontend_bucket_arn" {
  description = "Frontend S3 bucket ARN"
  type        = string
}

variable "cloudfront_distribution_arn" {
  description = "CloudFront distribution ARN"
  type        = string
}
