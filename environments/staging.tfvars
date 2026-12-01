environment = "staging"
aws_region  = "us-east-1"

vpc_cidr             = "10.20.0.0/16"
availability_zones   = ["us-east-1a", "us-east-1b"]
public_subnet_cidrs  = ["10.20.1.0/24", "10.20.2.0/24"]
private_subnet_cidrs = ["10.20.11.0/24", "10.20.12.0/24"]

portal_domain = "portal.staging.techo.example"
admin_domain  = "admin.staging.techo.example"
auth_domain   = "auth.staging.techo.example"

alb_certificate_arn        = "arn:aws:acm:us-east-1:000000000000:certificate/staging-alb-placeholder"
cloudfront_certificate_arn = "arn:aws:acm:us-east-1:000000000000:certificate/staging-cf-placeholder"

db_instance_class          = "db.t4g.small"
db_allocated_storage       = 30
db_multi_az                = false
db_backup_retention_period = 7
db_deletion_protection     = false
db_skip_final_snapshot     = true

service_desired_counts = {
  "portal-api"    = 1
  "admin-api"     = 1
  "contracts"     = 1
  "payments"      = 1
  "maintenance"   = 1
  "bot"           = 1
  "notifications" = 1
  "authelia"      = 1
  "lldap"         = 1
}

service_images = {
  "portal-api"    = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/portal-api:staging"
  "admin-api"     = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/admin-api:staging"
  "contracts"     = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/contracts:staging"
  "payments"      = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/payments:staging"
  "maintenance"   = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/maintenance:staging"
  "bot"           = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/bot:staging"
  "notifications" = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/notifications:staging"
  "authelia"      = "authelia/authelia:4.39.28"
  "lldap"         = "lldap/lldap:v0.6.3-alpine"
}

lambda_artifacts_bucket = "techo-staging-lambda-artifacts"
reminders_s3_key        = "reminders/staging.zip"
receipts_s3_key         = "receipts/staging.zip"

smtp_host = "email-smtp.us-east-1.amazonaws.com"
smtp_port = 587
mail_from = "avisos@staging.techo.example"

log_retention_days             = 30
secret_recovery_window_in_days = 14
