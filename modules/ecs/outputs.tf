output "alb_dns_name" {
  value = aws_lb.this.dns_name
}

output "alb_zone_id" {
  value = aws_lb.this.zone_id
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.this.name
}

output "ecs_service_name" {
  value = aws_ecs_service.this.name
}

output "ecs_service_arn" {
  value = aws_ecs_service.this.id
}

output "ecs_task_execution_role_arn" {
  value = aws_iam_role.task_execution.arn
}

output "ecs_task_role_arn" {
  value = aws_iam_role.task.arn
}

output "odpt_secret_name" {
  value = aws_secretsmanager_secret.odpt_api_key.name
}

output "odpt_secret_arn" {
  value = aws_secretsmanager_secret.odpt_api_key.arn
}
