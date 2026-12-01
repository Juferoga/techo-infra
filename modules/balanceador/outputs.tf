output "alb_arn" {
  value = aws_lb.main.arn
}

output "alb_dns_name" {
  value = aws_lb.main.dns_name
}

output "target_group_arns" {
  value = {
    "portal-api" = aws_lb_target_group.portal_api.arn
    "admin-api"  = aws_lb_target_group.admin_api.arn
    "authelia"   = aws_lb_target_group.authelia.arn
  }
}
