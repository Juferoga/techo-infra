variable "name_prefix" {
  type = string
}

variable "portal_domain" {
  type = string
}

variable "admin_domain" {
  type = string
}

variable "alb_dns_name" {
  type = string
}

variable "cloudfront_certificate_arn" {
  type = string
}

variable "price_class" {
  type    = string
  default = "PriceClass_100"
}
