output "files_bucket_name" {
  value = aws_s3_bucket.files.bucket
}

output "files_bucket_arn" {
  value = aws_s3_bucket.files.arn
}

output "frontend_bucket_names" {
  value = { for k, bucket in aws_s3_bucket.frontends : k => bucket.bucket }
}

output "cloudfront_distribution_ids" {
  value = { for k, dist in aws_cloudfront_distribution.frontends : k => dist.id }
}

output "cloudfront_domain_names" {
  value = { for k, dist in aws_cloudfront_distribution.frontends : k => dist.domain_name }
}
