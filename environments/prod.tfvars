environment = "prod"
aws_region  = "us-east-1"

vpc_cidr             = "10.30.0.0/16"
availability_zones   = ["us-east-1a", "us-east-1b"]
public_subnet_cidrs  = ["10.30.1.0/24", "10.30.2.0/24"]
private_subnet_cidrs = ["10.30.11.0/24", "10.30.12.0/24"]

portal_domain = "portal.techo.example"
admin_domain  = "admin.techo.example"
auth_domain   = "auth.techo.example"

alb_certificate_arn        = "arn:aws:acm:us-east-1:000000000000:certificate/prod-alb-placeholder"
cloudfront_certificate_arn = "arn:aws:acm:us-east-1:000000000000:certificate/prod-cf-placeholder"

db_instance_class          = "db.t4g.medium"
db_allocated_storage       = 50
db_multi_az                = true
db_backup_retention_period = 14
db_deletion_protection     = true
db_skip_final_snapshot     = false

service_desired_counts = {
  "portal-api"    = 2
  "admin-api"     = 2
  "contracts"     = 2
  "payments"      = 2
  "maintenance"   = 2
  "bot"           = 1
  "notifications" = 2
  "authelia"      = 2
  "lldap"         = 1
}

service_images = {
  "portal-api"    = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/portal-api:prod"
  "admin-api"     = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/admin-api:prod"
  "contracts"     = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/contracts:prod"
  "payments"      = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/payments:prod"
  "maintenance"   = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/maintenance:prod"
  "bot"           = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/bot:prod"
  "notifications" = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/notifications:prod"
  "authelia"      = "authelia/authelia:4.39.28"
  "lldap"         = "lldap/lldap:v0.6.3-alpine"
}

lambda_artifacts_bucket = "techo-prod-lambda-artifacts"
reminders_s3_key        = "reminders/prod.zip"
receipts_s3_key         = "receipts/prod.zip"

smtp_host = "email-smtp.us-east-1.amazonaws.com"
smtp_port = 587
mail_from = "avisos@techo.example"

log_retention_days             = 90
secret_recovery_window_in_days = 30

demo_required_flag = "enabled"
