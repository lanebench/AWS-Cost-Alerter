variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "alert_email" {
  description = "Email address to send cost alerts to"
  type        = string
  default     = "lanebench@gmail.com"
}

variable "cost_threshold" {
  description = "Daily spend threshold in USD that triggers an alert"
  type        = number
  default     = 5
}

variable "project_name" {
  description = "Name prefix for all resources"
  type        = string
  default     = "cost-alerter"
}