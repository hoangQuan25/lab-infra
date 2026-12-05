variable "name_prefix" {
  description = "Resource name prefix ({project}-{env})"
  type        = string
}

variable "retention_in_days" {
  description = "CloudWatch log retention in days"
  type        = number
}
