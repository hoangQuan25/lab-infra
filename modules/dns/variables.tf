variable "name_prefix" {
  description = "Resource name prefix ({project}-{env})"
  type        = string
}

variable "enable_custom_domain" {
  description = "Create ACM certificates and DNS validation records"
  type        = bool
  default     = false
}

variable "route53_zone_id" {
  description = "Route 53 Hosted Zone ID"
  type        = string
  default     = null
}

variable "frontend_domains" {
  description = "List of frontend domains (first element is primary)"
  type        = list(string)
  default     = []
}

variable "api_domain" {
  description = "Backend API domain name"
  type        = string
  default     = null
}
