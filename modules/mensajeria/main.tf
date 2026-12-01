locals {
  queue_event_filters = {
    "techo-notification-events" = [
      "lease.created",
      "invoice.issued",
      "invoice.overdue",
      "payment.registered",
      "receipt.ready",
      "maintenance.created",
      "maintenance.assigned",
      "maintenance.closed",
      "rent.reminder-due",
    ]
    "techo-receipt-requests" = [
      "receipt.requested",
    ]
    "techo-receipt-results" = [
      "receipt.generated",
      "receipt.failed",
    ]
  }
}

resource "aws_sns_topic" "domain_events" {
  name = "${var.name_prefix}-techo-domain-events"
}

resource "aws_sqs_queue" "dlq" {
  for_each = local.queue_event_filters

  name                      = "${var.name_prefix}-${each.key}-dlq"
  message_retention_seconds = var.dlq_retention_seconds
}

resource "aws_sqs_queue" "main" {
  for_each = local.queue_event_filters

  name = "${var.name_prefix}-${each.key}"
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq[each.key].arn
    maxReceiveCount     = var.max_receive_count
  })
}

resource "aws_sqs_queue" "subscription_dlq" {
  for_each = local.queue_event_filters

  name                      = "${var.name_prefix}-${each.key}-sub-dlq"
  message_retention_seconds = var.dlq_retention_seconds
}

data "aws_iam_policy_document" "sqs_from_sns" {
  for_each = local.queue_event_filters

  statement {
    actions   = ["sqs:SendMessage"]
    resources = [aws_sqs_queue.main[each.key].arn]

    principals {
      type        = "Service"
      identifiers = ["sns.amazonaws.com"]
    }

    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_sns_topic.domain_events.arn]
    }
  }
}

resource "aws_sqs_queue_policy" "main" {
  for_each = local.queue_event_filters

  queue_url = aws_sqs_queue.main[each.key].id
  policy    = data.aws_iam_policy_document.sqs_from_sns[each.key].json
}

data "aws_iam_policy_document" "subscription_dlq_from_sns" {
  for_each = local.queue_event_filters

  statement {
    actions   = ["sqs:SendMessage"]
    resources = [aws_sqs_queue.subscription_dlq[each.key].arn]

    principals {
      type        = "Service"
      identifiers = ["sns.amazonaws.com"]
    }

    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_sns_topic.domain_events.arn]
    }
  }
}

resource "aws_sqs_queue_policy" "subscription_dlq" {
  for_each = local.queue_event_filters

  queue_url = aws_sqs_queue.subscription_dlq[each.key].id
  policy    = data.aws_iam_policy_document.subscription_dlq_from_sns[each.key].json
}

resource "aws_sns_topic_subscription" "queues" {
  for_each = local.queue_event_filters

  topic_arn            = aws_sns_topic.domain_events.arn
  protocol             = "sqs"
  endpoint             = aws_sqs_queue.main[each.key].arn
  raw_message_delivery = true
  filter_policy_scope  = "MessageAttributes"
  filter_policy = jsonencode({
    eventType = each.value
  })
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.subscription_dlq[each.key].arn
  })

  depends_on = [
    aws_sqs_queue_policy.main,
    aws_sqs_queue_policy.subscription_dlq,
  ]
}
