environment = "dev"
aws_region  = "us-east-1"

vpc_cidr             = "10.10.0.0/16"
availability_zones   = ["us-east-1a", "us-east-1b"]
public_subnet_cidrs  = ["10.10.1.0/24", "10.10.2.0/24"]
private_subnet_cidrs = ["10.10.11.0/24", "10.10.12.0/24"]

portal_domain = "portal.dev.techo.example"
admin_domain  = "admin.dev.techo.example"
auth_domain   = "auth.dev.techo.example"

alb_certificate_arn        = "arn:aws:acm:us-east-1:000000000000:certificate/dev-alb-placeholder"
cloudfront_certificate_arn = "arn:aws:acm:us-east-1:000000000000:certificate/dev-cf-placeholder"

db_instance_class          = "db.t4g.micro"
db_allocated_storage       = 20
db_multi_az                = false
db_backup_retention_period = 1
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
  "portal-api"    = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/portal-api:dev"
  "admin-api"     = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/admin-api:dev"
  "contracts"     = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/contracts:dev"
  "payments"      = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/payments:dev"
  "maintenance"   = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/maintenance:dev"
  "bot"           = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/bot:dev"
  "notifications" = "000000000000.dkr.ecr.us-east-1.amazonaws.com/techo/notifications:dev"
  "authelia"      = "authelia/authelia:4.39.28"
  "lldap"         = "lldap/lldap:v0.6.3-alpine"
}

lambda_artifacts_bucket = "techo-dev-lambda-artifacts"
reminders_s3_key        = "reminders/dev.zip"
receipts_s3_key         = "receipts/dev.zip"

smtp_host = "email-smtp.us-east-1.amazonaws.com"
smtp_port = 587
mail_from = "avisos@dev.techo.example"

log_retention_days             = 14
secret_recovery_window_in_days = 7

demo_required_flag = "enabled"
