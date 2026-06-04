output "sns_topic_arn" {
  description = "ARN of the SNS cost alert topic"
  value       = aws_sns_topic.cost_alerts.arn
}

output "lambda_function_name" {
  description = "Name of the cost alerter Lambda function"
  value       = aws_lambda_function.cost_alerter.function_name
}

output "eventbridge_rule" {
  description = "Name of the EventBridge schedule rule"
  value       = aws_cloudwatch_event_rule.daily_trigger.name
}