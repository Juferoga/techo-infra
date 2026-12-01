output "reminders_function_arn" {
  value = aws_lambda_function.reminders.arn
}

output "receipts_function_arn" {
  value = aws_lambda_function.receipts.arn
}

output "reminders_rule_arn" {
  value = aws_cloudwatch_event_rule.reminders_daily.arn
}
