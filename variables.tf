variable "project_name" {
  type    = string
  default = "techo"
}

variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "El ambiente debe ser dev, staging o prod."
  }
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "vpc_cidr" {
  type = string
}

variable "availability_zones" {
  type = list(string)
}

variable "public_subnet_cidrs" {
  type = list(string)
}

variable "private_subnet_cidrs" {
  type = list(string)
}

variable "portal_domain" {
  type = string
}

variable "admin_domain" {
  type = string
}

variable "auth_domain" {
  type = string
}

variable "alb_certificate_arn" {
  type = string
}

variable "cloudfront_certificate_arn" {
  type = string
}

variable "alb_portal_client_secret" {
  type      = string
  sensitive = true
  default   = ""
}

variable "alb_admin_client_secret" {
  type      = string
  sensitive = true
  default   = ""
}

variable "db_instance_class" {
  type = string
}

variable "db_allocated_storage" {
  type = number
}

variable "db_multi_az" {
  type = bool
}

variable "db_backup_retention_period" {
  type = number
}

variable "db_deletion_protection" {
  type = bool
}

variable "db_skip_final_snapshot" {
  type = bool
}

variable "service_desired_counts" {
  type = map(number)
}

variable "service_images" {
  type = map(string)
}

variable "lambda_artifacts_bucket" {
  type = string
}

variable "reminders_s3_key" {
  type = string
}

variable "receipts_s3_key" {
  type = string
}

variable "smtp_host" {
  type = string
}

variable "smtp_port" {
  type    = number
  default = 587
}

variable "mail_from" {
  type = string
}

variable "log_retention_days" {
  type    = number
  default = 30
}

variable "secret_recovery_window_in_days" {
  type    = number
  default = 7
}

variable "demo_required_flag" {
  type = string
}
