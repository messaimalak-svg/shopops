
output "lambda_function_arn" {
  description = "ARN of the incident handler Lambda"
  value       = aws_lambda_function.incident_handler.arn
}

output "sns_topic_arn" {
  description = "ARN of the incident alerts SNS topic"
  value       = aws_sns_topic.incidents.arn
}
