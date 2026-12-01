variable "name_prefix" {
  type = string
}

variable "service_name" {
  type = string
}

variable "cluster_arn" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "image" {
  type = string
}

variable "container_port" {
  type = number
}

variable "extra_ports" {
  type    = list(number)
  default = []
}

variable "cpu" {
  type    = number
  default = 256
}

variable "memory" {
  type    = number
  default = 512
}

variable "desired_count" {
  type    = number
  default = 1
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "security_group_id" {
  type = string
}

variable "environment" {
  type    = map(string)
  default = {}
}

variable "secrets" {
  type    = map(string)
  default = {}
}

variable "target_group_arn" {
  type    = string
  default = null
}

variable "service_discovery_namespace_id" {
  type    = string
  default = null
}

variable "task_policy_json" {
  type    = string
  default = null
}

variable "log_retention_days" {
  type    = number
  default = 30
}

variable "readonly_root_filesystem" {
  type    = bool
  default = false
}
