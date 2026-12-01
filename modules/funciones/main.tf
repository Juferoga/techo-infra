data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_cloudwatch_log_group" "reminders" {
  name              = "/aws/lambda/${var.name_prefix}-techo-reminders"
  retention_in_days = var.log_retention_days
}

resource "aws_iam_role" "reminders" {
  name               = "${var.name_prefix}-techo-reminders-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

data "aws_iam_policy_document" "reminders" {
  statement {
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["${aws_cloudwatch_log_group.reminders.arn}:*"]
  }

  statement {
    actions = [
      "ec2:CreateNetworkInterface",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DeleteNetworkInterface",
    ]
    resources = ["*"]
  }

  statement {
    actions   = ["sns:Publish"]
    resources = [var.domain_events_topic_arn]
  }
}

resource "aws_iam_role_policy" "reminders" {
  name   = "${var.name_prefix}-techo-reminders-policy"
  role   = aws_iam_role.reminders.id
  policy = data.aws_iam_policy_document.reminders.json
}

resource "aws_lambda_function" "reminders" {
  function_name = "${var.name_prefix}-techo-reminders"
  role          = aws_iam_role.reminders.arn
  runtime       = "python3.12"
  handler       = "handler.lambda_handler"
  s3_bucket     = var.artifacts_bucket
  s3_key        = var.reminders_s3_key
  timeout       = 30
  memory_size   = 256

  vpc_config {
    subnet_ids         = var.private_subnet_ids
    security_group_ids = [var.security_group_id]
  }

  environment {
    variables = {
      APP_ENV         = var.environment
      EVENT_PUBLISHER = "sns"
      SNS_TOPIC_ARN   = var.domain_events_topic_arn
      PAYMENTS_URL    = var.payments_url
    }
  }

  depends_on = [aws_cloudwatch_log_group.reminders]
}

resource "aws_cloudwatch_event_rule" "reminders_daily" {
  name                = "${var.name_prefix}-techo-reminders-daily"
  schedule_expression = var.reminders_schedule_expression
}

resource "aws_cloudwatch_event_target" "reminders_daily" {
  rule      = aws_cloudwatch_event_rule.reminders_daily.name
  target_id = "techo-reminders"
  arn       = aws_lambda_function.reminders.arn
}

resource "aws_lambda_permission" "reminders_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.reminders.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.reminders_daily.arn
}

resource "aws_cloudwatch_log_group" "receipts" {
  name              = "/aws/lambda/${var.name_prefix}-techo-receipts"
  retention_in_days = var.log_retention_days
}

resource "aws_iam_role" "receipts" {
  name               = "${var.name_prefix}-techo-receipts-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

data "aws_iam_policy_document" "receipts" {
  statement {
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["${aws_cloudwatch_log_group.receipts.arn}:*"]
  }

  statement {
    actions = [
      "ec2:CreateNetworkInterface",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DeleteNetworkInterface",
    ]
    resources = ["*"]
  }

  statement {
    actions = [
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
    ]
    resources = [var.receipt_requests_queue_arn]
  }

  statement {
    actions   = ["sns:Publish"]
    resources = [var.domain_events_topic_arn]
  }

  statement {
    actions   = ["s3:PutObject"]
    resources = ["${var.files_bucket_arn}/receipts/*"]
  }
}

resource "aws_iam_role_policy" "receipts" {
  name   = "${var.name_prefix}-techo-receipts-policy"
  role   = aws_iam_role.receipts.id
  policy = data.aws_iam_policy_document.receipts.json
}

resource "aws_lambda_function" "receipts" {
  function_name = "${var.name_prefix}-techo-receipts"
  role          = aws_iam_role.receipts.arn
  runtime       = "nodejs22.x"
  handler       = "dist/handler.handler"
  s3_bucket     = var.artifacts_bucket
  s3_key        = var.receipts_s3_key
  timeout       = 30
  memory_size   = 512

  vpc_config {
    subnet_ids         = var.private_subnet_ids
    security_group_ids = [var.security_group_id]
  }

  environment {
    variables = {
      APP_ENV         = var.environment
      EVENT_PUBLISHER = "sns"
      SNS_TOPIC_ARN   = var.domain_events_topic_arn
      S3_BUCKET       = var.files_bucket_name
    }
  }

  depends_on = [aws_cloudwatch_log_group.receipts]
}

resource "aws_lambda_event_source_mapping" "receipts_sqs" {
  event_source_arn        = var.receipt_requests_queue_arn
  function_name           = aws_lambda_function.receipts.arn
  batch_size              = 5
  function_response_types = ["ReportBatchItemFailures"]
}
