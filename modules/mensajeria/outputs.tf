output "topic_arn" {
  value = aws_sns_topic.domain_events.arn
}

output "queue_urls" {
  value = { for k, q in aws_sqs_queue.main : k => q.url }
}

output "queue_arns" {
  value = { for k, q in aws_sqs_queue.main : k => q.arn }
}

output "dlq_arns" {
  value = { for k, q in aws_sqs_queue.dlq : k => q.arn }
}

output "subscription_dlq_arns" {
  value = { for k, q in aws_sqs_queue.subscription_dlq : k => q.arn }
}
