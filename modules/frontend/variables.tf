variable "name_prefix" {
  description = "Resource name prefix ({project}-{env})"
  type        = string
}

variable "enable_custom_domain" {
  description = "Attach custom domain and ACM certificate to CloudFront"
  type        = bool
  default     = false
}

variable "frontend_domains" {
  description = "Custom domain aliases for CloudFront"
  type        = list(string)
  default     = []
}

variable "acm_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for CloudFront"
  type        = string
  default     = null
}

variable "price_class" {
  description = "CloudFront price class"
  type        = string
  default     = "PriceClass_200"
}

variable "force_destroy" {
  description = "Allow destroying non-empty frontend S3 bucket"
  type        = bool
  default     = false
}
