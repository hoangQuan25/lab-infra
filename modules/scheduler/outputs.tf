output "lambda_function_name" {
  value = aws_lambda_function.this.function_name
}

output "stop_schedule_name" {
  value = aws_scheduler_schedule.stop.name
}

output "start_schedule_name" {
  value = var.enable_start_schedule ? aws_scheduler_schedule.start[0].name : null
}

output "sns_topic_arn" {
  value = local.enable_notifications ? aws_sns_topic.alerts[0].arn : null
}
