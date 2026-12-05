variable "name_prefix" {
  description = "Resource name prefix ({project}-{env})"
  type        = string
}

variable "max_image_count" {
  description = "Maximum number of ECR images to retain"
  type        = number
  default     = 10
}

variable "force_delete" {
  description = "Allow deleting non-empty ECR repository"
  type        = bool
  default     = false
}
