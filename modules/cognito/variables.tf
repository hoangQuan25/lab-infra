variable "name_prefix" {
  description = "Resource name prefix ({project}-{env})"
  type        = string
}

variable "deletion_protection" {
  description = "Enable Cognito User Pool deletion protection"
  type        = bool
  default     = false
}
