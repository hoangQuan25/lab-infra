variable "name_prefix" {
  type        = string
  description = "Resource name prefix ({project}-{env})"
}

variable "ecs_cluster_name" {
  type        = string
  description = "Name of the ECS cluster"
}

variable "ecs_service_name" {
  type        = string
  description = "Name of the ECS service"
}

variable "ecs_service_arn" {
  type        = string
  description = "ARN of the ECS service"
}

variable "rds_instance_id" {
  type        = string
  description = "Identifier of the RDS DB instance"
}

variable "rds_instance_arn" {
  type        = string
  description = "ARN of the RDS DB instance"
}

variable "bastion_instance_id" {
  type        = string
  description = "EC2 instance ID of the Bastion host"
}

variable "bastion_instance_arn" {
  type        = string
  description = "ARN of the Bastion EC2 instance"
}

variable "start_desired_count" {
  type        = number
  description = "ECS desired task count when starting the environment"
  default     = 1
}

variable "enable_start_schedule" {
  type        = bool
  description = "Whether to create the daily start EventBridge schedule"
  default     = false
}

variable "stop_schedule_expression" {
  type        = string
  description = "EventBridge schedule expression for stopping resources"
  default     = "cron(0 2 * * ? *)"
}

variable "start_schedule_expression" {
  type        = string
  description = "EventBridge schedule expression for starting resources"
  default     = "cron(0 10 * * ? *)"
}

variable "schedule_timezone" {
  type        = string
  description = "IANA timezone for EventBridge schedules"
  default     = "Asia/Tokyo"
}

variable "log_retention_days" {
  type        = number
  description = "CloudWatch log retention in days for the scheduler Lambda"
  default     = 14
}

variable "notification_email" {
  type        = string
  description = "Optional email address to receive error notifications via SNS"
  default     = ""
}
