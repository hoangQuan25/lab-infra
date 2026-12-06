variable "name_prefix" {
  description = "Resource name prefix ({project}-{env})"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "availability_zones" {
  description = "List of 2 availability zones"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
}

variable "app_port" {
  description = "Backend container port"
  type        = number
  default     = 8080
}

variable "enable_nat_gateway" {
  description = "Create Multi-AZ NAT Gateways and route private subnets through them"
  type        = bool
  default     = false
}
