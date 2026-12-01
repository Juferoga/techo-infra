locals {
  oidc_issuer = "https://${var.auth_domain}"
  oidc_scope  = "openid profile email groups"
}

resource "aws_lb" "main" {
  name               = "${var.name_prefix}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_security_group_id]
  subnets            = var.public_subnet_ids

  drop_invalid_header_fields = true
}

resource "aws_lb_target_group" "portal_api" {
  name        = "${var.name_prefix}-portal-api"
  port        = 8101
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  health_check {
    path                = "/health"
    matcher             = "200"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 30
    timeout             = 5
  }
}

resource "aws_lb_target_group" "admin_api" {
  name        = "${var.name_prefix}-admin-api"
  port        = 8102
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  health_check {
    path                = "/health"
    matcher             = "200"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 30
    timeout             = 5
  }
}

resource "aws_lb_target_group" "authelia" {
  name        = "${var.name_prefix}-authelia"
  port        = 9091
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id

  health_check {
    path                = "/api/health"
    matcher             = "200"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 30
    timeout             = 5
  }
}

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.main.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.certificate_arn

  default_action {
    type = "fixed-response"

    fixed_response {
      content_type = "application/json"
      message_body = "{\"type\":\"about:blank\",\"title\":\"No encontrado\",\"status\":404,\"code\":\"NOT_FOUND\",\"errors\":[]}"
      status_code  = "404"
    }
  }
}

resource "aws_lb_listener_rule" "block_internal_paths" {
  listener_arn = aws_lb_listener.https.arn
  priority     = 10

  action {
    type = "fixed-response"

    fixed_response {
      content_type = "application/json"
      message_body = "{\"type\":\"about:blank\",\"title\":\"No encontrado\",\"status\":404,\"code\":\"NOT_FOUND\",\"errors\":[]}"
      status_code  = "404"
    }
  }

  condition {
    path_pattern {
      values = [
        "/api/bot/*",
        "/api/health",
        "/api/metrics",
      ]
    }
  }
}

resource "aws_lb_listener_rule" "authelia" {
  listener_arn = aws_lb_listener.https.arn
  priority     = 20

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.authelia.arn
  }

  condition {
    host_header {
      values = [var.auth_domain]
    }
  }
}

resource "aws_lb_listener_rule" "portal_api" {
  listener_arn = aws_lb_listener.https.arn
  priority     = 30

  action {
    type  = "authenticate-oidc"
    order = 1

    authenticate_oidc {
      authorization_endpoint     = "${local.oidc_issuer}/api/oidc/authorization"
      client_id                  = "alb-portal"
      client_secret              = var.alb_portal_client_secret
      issuer                     = local.oidc_issuer
      token_endpoint             = "${local.oidc_issuer}/api/oidc/token"
      user_info_endpoint         = "${local.oidc_issuer}/api/oidc/userinfo"
      scope                      = local.oidc_scope
      on_unauthenticated_request = "deny"
    }
  }

  action {
    type             = "forward"
    order            = 2
    target_group_arn = aws_lb_target_group.portal_api.arn
  }

  condition {
    host_header {
      values = [var.portal_domain]
    }
  }

  condition {
    path_pattern {
      values = ["/api/*"]
    }
  }
}

resource "aws_lb_listener_rule" "portal_oauth2" {
  listener_arn = aws_lb_listener.https.arn
  priority     = 35

  action {
    type  = "authenticate-oidc"
    order = 1

    authenticate_oidc {
      authorization_endpoint     = "${local.oidc_issuer}/api/oidc/authorization"
      client_id                  = "alb-portal"
      client_secret              = var.alb_portal_client_secret
      issuer                     = local.oidc_issuer
      token_endpoint             = "${local.oidc_issuer}/api/oidc/token"
      user_info_endpoint         = "${local.oidc_issuer}/api/oidc/userinfo"
      scope                      = local.oidc_scope
      on_unauthenticated_request = "authenticate"
    }
  }

  action {
    type             = "forward"
    order            = 2
    target_group_arn = aws_lb_target_group.portal_api.arn
  }

  condition {
    host_header {
      values = [var.portal_domain]
    }
  }

  condition {
    path_pattern {
      values = ["/oauth2/*"]
    }
  }
}

resource "aws_lb_listener_rule" "admin_api" {
  listener_arn = aws_lb_listener.https.arn
  priority     = 40

  action {
    type  = "authenticate-oidc"
    order = 1

    authenticate_oidc {
      authorization_endpoint     = "${local.oidc_issuer}/api/oidc/authorization"
      client_id                  = "alb-admin"
      client_secret              = var.alb_admin_client_secret
      issuer                     = local.oidc_issuer
      token_endpoint             = "${local.oidc_issuer}/api/oidc/token"
      user_info_endpoint         = "${local.oidc_issuer}/api/oidc/userinfo"
      scope                      = local.oidc_scope
      on_unauthenticated_request = "deny"
    }
  }

  action {
    type             = "forward"
    order            = 2
    target_group_arn = aws_lb_target_group.admin_api.arn
  }

  condition {
    host_header {
      values = [var.admin_domain]
    }
  }

  condition {
    path_pattern {
      values = ["/api/*"]
    }
  }
}

resource "aws_lb_listener_rule" "admin_oauth2" {
  listener_arn = aws_lb_listener.https.arn
  priority     = 45

  action {
    type  = "authenticate-oidc"
    order = 1

    authenticate_oidc {
      authorization_endpoint     = "${local.oidc_issuer}/api/oidc/authorization"
      client_id                  = "alb-admin"
      client_secret              = var.alb_admin_client_secret
      issuer                     = local.oidc_issuer
      token_endpoint             = "${local.oidc_issuer}/api/oidc/token"
      user_info_endpoint         = "${local.oidc_issuer}/api/oidc/userinfo"
      scope                      = local.oidc_scope
      on_unauthenticated_request = "authenticate"
    }
  }

  action {
    type             = "forward"
    order            = 2
    target_group_arn = aws_lb_target_group.admin_api.arn
  }

  condition {
    host_header {
      values = [var.admin_domain]
    }
  }

  condition {
    path_pattern {
      values = ["/oauth2/*"]
    }
  }
}
