variable "name_prefix" {
  description = "Resource name prefix ({project}-{env})"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID where the bastion host is placed (public in dev, private in prod)"
  type        = string
}

variable "security_group_id" {
  description = "Bastion security group ID"
  type        = string
}

variable "associate_public_ip" {
  description = "Whether to associate a public IP address (true in dev, false in prod)"
  type        = bool
  default     = false
}

variable "instance_type" {
  description = "EC2 instance type for bastion host"
  type        = string
  default     = "t3.micro"
}
