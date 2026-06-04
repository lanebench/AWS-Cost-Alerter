terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# SNS Topic - this is what sends the email alert
resource "aws_sns_topic" "cost_alerts" {
  name = "${var.project_name}-alerts"
}

# SNS Subscription - connects your email to the topic
resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.cost_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# IAM Role - gives Lambda permission to run
resource "aws_iam_role" "lambda_role" {
  name = "${var.project_name}-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# IAM Policy - defines exactly what Lambda is allowed to do
resource "aws_iam_role_policy" "lambda_policy" {
  name = "${var.project_name}-lambda-policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ce:GetCostAndUsage"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.cost_alerts.arn
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      }
    ]
  })
}

# Lambda Function
resource "aws_lambda_function" "cost_alerter" {
  filename         = "lambda/cost-alerter.zip"
  function_name    = var.project_name
  role             = aws_iam_role.lambda_role.arn
  handler          = "cost_alerter.lambda_handler"
  runtime          = "python3.12"
  source_code_hash = filebase64sha256("lambda/cost-alerter.zip")

  environment {
    variables = {
      SNS_TOPIC_ARN  = aws_sns_topic.cost_alerts.arn
      COST_THRESHOLD = tostring(var.cost_threshold)
    }
  }
}

# EventBridge Rule - triggers Lambda on a schedule
resource "aws_cloudwatch_event_rule" "daily_trigger" {
  name                = "${var.project_name}-daily"
  description         = "Triggers cost alerter Lambda every day at 8am UTC"
  schedule_expression = "cron(0 8 * * ? *)"
}

# EventBridge Target - connects the rule to the Lambda
resource "aws_cloudwatch_event_target" "lambda_target" {
  rule      = aws_cloudwatch_event_rule.daily_trigger.name
  target_id = "CostAlerterLambda"
  arn       = aws_lambda_function.cost_alerter.arn
}

# Permission - allows EventBridge to invoke Lambda
resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowEventBridgeInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.cost_alerter.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.daily_trigger.arn
}