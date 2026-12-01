locals {
  name_prefix        = "${var.project_name}-${var.environment}"
  internal_namespace = "${var.environment}.techo.internal"
  oidc_issuer        = "https://${var.auth_domain}"
  files_bucket_url   = "https://${module.almacenamiento.files_bucket_name}.s3.${var.aws_region}.amazonaws.com"
}

module "red" {
  source = "./modules/red"

  name_prefix          = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
}

module "base_datos" {
  source = "./modules/base-datos"

  name_prefix                = local.name_prefix
  vpc_id                     = module.red.vpc_id
  private_subnet_ids         = module.red.private_subnet_ids
  allowed_security_group_ids = module.red.database_client_security_group_ids
  instance_class             = var.db_instance_class
  allocated_storage          = var.db_allocated_storage
  multi_az                   = var.db_multi_az
  backup_retention_period    = var.db_backup_retention_period
  deletion_protection        = var.db_deletion_protection
  skip_final_snapshot        = var.db_skip_final_snapshot
}

module "secretos" {
  source = "./modules/secretos"

  name_prefix             = local.name_prefix
  recovery_window_in_days = var.secret_recovery_window_in_days
}

module "mensajeria" {
  source = "./modules/mensajeria"

  name_prefix = local.name_prefix
}

module "balanceador" {
  source = "./modules/balanceador"

  name_prefix              = local.name_prefix
  vpc_id                   = module.red.vpc_id
  public_subnet_ids        = module.red.public_subnet_ids
  alb_security_group_id    = module.red.alb_security_group_id
  certificate_arn          = var.alb_certificate_arn
  portal_domain            = var.portal_domain
  admin_domain             = var.admin_domain
  auth_domain              = var.auth_domain
  alb_portal_client_secret = var.alb_portal_client_secret
  alb_admin_client_secret  = var.alb_admin_client_secret
}

module "almacenamiento" {
  source = "./modules/almacenamiento"

  name_prefix                = local.name_prefix
  portal_domain              = var.portal_domain
  admin_domain               = var.admin_domain
  alb_dns_name               = module.balanceador.alb_dns_name
  cloudfront_certificate_arn = var.cloudfront_certificate_arn
}

resource "aws_ecs_cluster" "main" {
  name = "${local.name_prefix}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}

resource "aws_service_discovery_private_dns_namespace" "internal" {
  name = local.internal_namespace
  vpc  = module.red.vpc_id
}

data "aws_iam_policy_document" "contracts_task" {
  statement {
    actions   = ["sns:Publish"]
    resources = [module.mensajeria.topic_arn]
  }

  statement {
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = [
      "${module.almacenamiento.files_bucket_arn}/units/*",
      "${module.almacenamiento.files_bucket_arn}/leases/*",
    ]
  }
}

data "aws_iam_policy_document" "payments_task" {
  statement {
    actions   = ["sns:Publish"]
    resources = [module.mensajeria.topic_arn]
  }

  statement {
    actions = [
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
    ]
    resources = [module.mensajeria.queue_arns["techo-receipt-results"]]
  }

  statement {
    actions   = ["s3:GetObject"]
    resources = ["${module.almacenamiento.files_bucket_arn}/receipts/*"]
  }
}

data "aws_iam_policy_document" "maintenance_task" {
  statement {
    actions   = ["sns:Publish"]
    resources = [module.mensajeria.topic_arn]
  }

  statement {
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = ["${module.almacenamiento.files_bucket_arn}/maintenance/*"]
  }
}

data "aws_iam_policy_document" "notifications_task" {
  statement {
    actions = [
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
    ]
    resources = [module.mensajeria.queue_arns["techo-notification-events"]]
  }
}

locals {
  ecs_services = {
    "portal-api" = {
      port             = 8101
      extra_ports      = []
      cpu              = 256
      memory           = 512
      target_group_arn = module.balanceador.target_group_arns["portal-api"]
      task_policy_json = null
      environment = {
        PORT              = "8101"
        APP_ENV           = var.environment
        IDENTITY_PROVIDER = "alb-oidc"
        ALB_ARN           = module.balanceador.alb_arn
        OIDC_ISSUER       = local.oidc_issuer
        CONTRACTS_URL     = "http://contracts.${local.internal_namespace}:8201"
        PAYMENTS_URL      = "http://payments.${local.internal_namespace}:8202"
        MAINTENANCE_URL   = "http://maintenance.${local.internal_namespace}:8203"
        BOT_URL           = "http://bot.${local.internal_namespace}:8301"
      }
      secrets = {
        API_KEY_BOT = module.secretos.secret_arns["api-key-bot"]
      }
    }
    "admin-api" = {
      port             = 8102
      extra_ports      = []
      cpu              = 256
      memory           = 512
      target_group_arn = module.balanceador.target_group_arns["admin-api"]
      task_policy_json = null
      environment = {
        PORT              = "8102"
        APP_ENV           = var.environment
        IDENTITY_PROVIDER = "alb-oidc"
        ALB_ARN           = module.balanceador.alb_arn
        OIDC_ISSUER       = local.oidc_issuer
        CONTRACTS_URL     = "http://contracts.${local.internal_namespace}:8201"
        PAYMENTS_URL      = "http://payments.${local.internal_namespace}:8202"
        MAINTENANCE_URL   = "http://maintenance.${local.internal_namespace}:8203"
        LDAP_GRAPHQL_URL  = "http://lldap.${local.internal_namespace}:17170"
        LDAP_ADMIN_USER   = "admin"
      }
      secrets = {
        LDAP_ADMIN_PASSWORD = module.secretos.secret_arns["lldap-admin"]
      }
    }
    "contracts" = {
      port             = 8201
      extra_ports      = []
      cpu              = 512
      memory           = 1024
      target_group_arn = null
      task_policy_json = data.aws_iam_policy_document.contracts_task.json
      environment = {
        PORT               = "8201"
        APP_ENV            = var.environment
        AWS_REGION         = var.aws_region
        DB_HOST            = module.base_datos.endpoint
        DB_PORT            = tostring(module.base_datos.port)
        DB_NAME            = module.base_datos.db_name
        DB_SCHEMA          = "contracts"
        DB_USER            = "contracts_app"
        EVENT_PUBLISHER    = "sns"
        SNS_TOPIC_ARN      = module.mensajeria.topic_arn
        S3_BUCKET          = module.almacenamiento.files_bucket_name
        S3_PUBLIC_ENDPOINT = local.files_bucket_url
      }
      secrets = {
        DB_PASSWORD = module.secretos.secret_arns["db-contracts"]
      }
    }
    "payments" = {
      port             = 8202
      extra_ports      = []
      cpu              = 512
      memory           = 1024
      target_group_arn = null
      task_policy_json = data.aws_iam_policy_document.payments_task.json
      environment = {
        PORT                      = "8202"
        APP_ENV                   = var.environment
        AWS_REGION                = var.aws_region
        DB_HOST                   = module.base_datos.endpoint
        DB_PORT                   = tostring(module.base_datos.port)
        DB_NAME                   = module.base_datos.db_name
        DB_SCHEMA                 = "payments"
        DB_USER                   = "payments_app"
        EVENT_PUBLISHER           = "sns"
        SNS_TOPIC_ARN             = module.mensajeria.topic_arn
        QUEUE_RECEIPT_RESULTS_URL = module.mensajeria.queue_urls["techo-receipt-results"]
        S3_BUCKET                 = module.almacenamiento.files_bucket_name
        S3_PUBLIC_ENDPOINT        = local.files_bucket_url
        CONTRACTS_URL             = "http://contracts.${local.internal_namespace}:8201"
      }
      secrets = {
        DB_PASSWORD = module.secretos.secret_arns["db-payments"]
      }
    }
    "maintenance" = {
      port             = 8203
      extra_ports      = []
      cpu              = 256
      memory           = 512
      target_group_arn = null
      task_policy_json = data.aws_iam_policy_document.maintenance_task.json
      environment = {
        PORT               = "8203"
        APP_ENV            = var.environment
        AWS_REGION         = var.aws_region
        DB_HOST            = module.base_datos.endpoint
        DB_PORT            = tostring(module.base_datos.port)
        DB_NAME            = module.base_datos.db_name
        DB_SCHEMA          = "maintenance"
        DB_USER            = "maintenance_app"
        EVENT_PUBLISHER    = "sns"
        SNS_TOPIC_ARN      = module.mensajeria.topic_arn
        S3_BUCKET          = module.almacenamiento.files_bucket_name
        S3_PUBLIC_ENDPOINT = local.files_bucket_url
        CONTRACTS_URL      = "http://contracts.${local.internal_namespace}:8201"
      }
      secrets = {
        DB_PASSWORD = module.secretos.secret_arns["db-maintenance"]
      }
    }
    "bot" = {
      port             = 8301
      extra_ports      = []
      cpu              = 256
      memory           = 512
      target_group_arn = null
      task_policy_json = null
      environment = {
        PORT           = "8301"
        APP_ENV        = var.environment
        DB_HOST        = module.base_datos.endpoint
        DB_PORT        = tostring(module.base_datos.port)
        DB_NAME        = module.base_datos.db_name
        DB_SCHEMA      = "bot"
        DB_USER        = "bot_app"
        PORTAL_API_URL = "http://portal-api.${local.internal_namespace}:8101"
      }
      secrets = {
        DB_PASSWORD    = module.secretos.secret_arns["db-bot"]
        API_KEY_BOT    = module.secretos.secret_arns["api-key-bot"]
        TELEGRAM_TOKEN = module.secretos.secret_arns["telegram-token"]
      }
    }
    "notifications" = {
      port             = 8302
      extra_ports      = []
      cpu              = 256
      memory           = 512
      target_group_arn = null
      task_policy_json = data.aws_iam_policy_document.notifications_task.json
      environment = {
        PORT                    = "8302"
        APP_ENV                 = var.environment
        AWS_REGION              = var.aws_region
        DB_HOST                 = module.base_datos.endpoint
        DB_PORT                 = tostring(module.base_datos.port)
        DB_NAME                 = module.base_datos.db_name
        DB_SCHEMA               = "notifications"
        DB_USER                 = "notifications_app"
        QUEUE_NOTIFICATIONS_URL = module.mensajeria.queue_urls["techo-notification-events"]
        BOT_URL                 = "http://bot.${local.internal_namespace}:8301"
        LDAP_GRAPHQL_URL        = "http://lldap.${local.internal_namespace}:17170"
        LDAP_ADMIN_USER         = "admin"
        SMTP_HOST               = var.smtp_host
        SMTP_PORT               = tostring(var.smtp_port)
        MAIL_FROM               = var.mail_from
      }
      secrets = {
        DB_PASSWORD         = module.secretos.secret_arns["db-notifications"]
        API_KEY_BOT         = module.secretos.secret_arns["api-key-bot"]
        LDAP_ADMIN_PASSWORD = module.secretos.secret_arns["lldap-admin"]
        SMTP_USER           = module.secretos.secret_arns["smtp-user"]
        SMTP_PASSWORD       = module.secretos.secret_arns["smtp-password"]
      }
    }
    "authelia" = {
      port             = 9091
      extra_ports      = []
      cpu              = 256
      memory           = 512
      target_group_arn = module.balanceador.target_group_arns["authelia"]
      task_policy_json = null
      environment = {
        APP_ENV = var.environment
      }
      secrets = {
        AUTHELIA_SESSION_SECRET                       = module.secretos.secret_arns["authelia-session"]
        AUTHELIA_STORAGE_ENCRYPTION_KEY               = module.secretos.secret_arns["authelia-storage"]
        AUTHELIA_IDENTITY_PROVIDERS_OIDC_HMAC_SECRET  = module.secretos.secret_arns["authelia-oidc-hmac"]
        AUTHELIA_IDENTITY_PROVIDERS_OIDC_JWKS_0_KEY   = module.secretos.secret_arns["authelia-oidc-jwks"]
        AUTHELIA_AUTHENTICATION_BACKEND_LDAP_PASSWORD = module.secretos.secret_arns["lldap-admin"]
      }
    }
    "lldap" = {
      port             = 17170
      extra_ports      = [3890]
      cpu              = 256
      memory           = 512
      target_group_arn = null
      task_policy_json = null
      environment = {
        LLDAP_LDAP_BASE_DN = "dc=techo,dc=local"
      }
      secrets = {
        LLDAP_LDAP_USER_PASS = module.secretos.secret_arns["lldap-admin"]
        LLDAP_JWT_SECRET     = module.secretos.secret_arns["lldap-jwt"]
        LLDAP_KEY_SEED       = module.secretos.secret_arns["lldap-key-seed"]
      }
    }
  }
}

module "servicio_ecs" {
  for_each = local.ecs_services
  source   = "./modules/servicio-ecs"

  name_prefix                    = local.name_prefix
  service_name                   = each.key
  cluster_arn                    = aws_ecs_cluster.main.arn
  aws_region                     = var.aws_region
  image                          = var.service_images[each.key]
  container_port                 = each.value.port
  extra_ports                    = each.value.extra_ports
  cpu                            = each.value.cpu
  memory                         = each.value.memory
  desired_count                  = var.service_desired_counts[each.key]
  private_subnet_ids             = module.red.private_subnet_ids
  security_group_id              = module.red.service_security_group_ids[each.key]
  environment                    = each.value.environment
  secrets                        = each.value.secrets
  target_group_arn               = each.value.target_group_arn
  service_discovery_namespace_id = aws_service_discovery_private_dns_namespace.internal.id
  task_policy_json               = each.value.task_policy_json
  log_retention_days             = var.log_retention_days
}

module "funciones" {
  source = "./modules/funciones"

  name_prefix                = local.name_prefix
  environment                = var.environment
  private_subnet_ids         = module.red.private_subnet_ids
  security_group_id          = module.red.lambdas_security_group_id
  artifacts_bucket           = var.lambda_artifacts_bucket
  reminders_s3_key           = var.reminders_s3_key
  receipts_s3_key            = var.receipts_s3_key
  payments_url               = "http://payments.${local.internal_namespace}:8202"
  domain_events_topic_arn    = module.mensajeria.topic_arn
  receipt_requests_queue_arn = module.mensajeria.queue_arns["techo-receipt-requests"]
  files_bucket_name          = module.almacenamiento.files_bucket_name
  files_bucket_arn           = module.almacenamiento.files_bucket_arn
  log_retention_days         = var.log_retention_days
}
