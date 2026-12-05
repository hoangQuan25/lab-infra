resource "aws_cloudwatch_log_group" "ecs" {
  name              = "/ecs/${var.name_prefix}-server"
  retention_in_days = var.retention_in_days

  tags = {
    Name = "/ecs/${var.name_prefix}-server"
  }
}
