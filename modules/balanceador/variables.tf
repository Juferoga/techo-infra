variable "name_prefix" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "alb_security_group_id" {
  type = string
}

variable "certificate_arn" {
  type = string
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

variable "alb_portal_client_secret" {
  type      = string
  sensitive = true
}

variable "alb_admin_client_secret" {
  type      = string
  sensitive = true
}
