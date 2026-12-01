locals {
  secret_keys = toset([
    "db-owner",
    "db-contracts",
    "db-payments",
    "db-maintenance",
    "db-bot",
    "db-notifications",
    "authelia-session",
    "authelia-storage",
    "authelia-oidc-hmac",
    "authelia-oidc-jwks",
    "lldap-admin",
    "lldap-jwt",
    "lldap-key-seed",
    "api-key-bot",
    "telegram-token",
    "smtp-user",
    "smtp-password",
  ])
}

resource "aws_secretsmanager_secret" "entries" {
  for_each = local.secret_keys

  name                    = "${var.name_prefix}/${each.key}"
  recovery_window_in_days = var.recovery_window_in_days
}
