variable "name_prefix" {
  type = string
}

variable "environment" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "security_group_id" {
  type = string
}

variable "artifacts_bucket" {
  type = string
}

variable "reminders_s3_key" {
  type = string
}

variable "receipts_s3_key" {
  type = string
}

variable "payments_url" {
  type = string
}

variable "domain_events_topic_arn" {
  type = string
}

variable "receipt_requests_queue_arn" {
  type = string
}

variable "files_bucket_name" {
  type = string
}

variable "files_bucket_arn" {
  type = string
}

variable "reminders_schedule_expression" {
  type    = string
  default = "cron(0 12 * * ? *)"
}

variable "log_retention_days" {
  type    = number
  default = 30
}
