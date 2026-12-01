variable "name_prefix" {
  type = string
}

variable "dlq_retention_seconds" {
  type    = number
  default = 1209600
}

variable "max_receive_count" {
  type    = number
  default = 5
}
