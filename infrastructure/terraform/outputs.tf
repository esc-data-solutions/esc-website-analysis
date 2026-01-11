output "s3_bucket_name" {
  value       = aws_s3_bucket.analytics_data.id
  description = "Name of the S3 bucket for analytics data"
}

output "s3_bucket_arn" {
  value       = aws_s3_bucket.analytics_data.arn
  description = "ARN of the S3 bucket"
}

output "lambda_extractor_function_name" {
  value       = aws_lambda_function.extractor.function_name
  description = "Name of the extractor Lambda function"
}

output "lambda_extractor_arn" {
  value       = aws_lambda_function.extractor.arn
  description = "ARN of the extractor Lambda function"
}

output "lambda_transformer_function_name" {
  value       = aws_lambda_function.transformer.function_name
  description = "Name of the transformer Lambda function"
}

output "lambda_transformer_arn" {
  value       = aws_lambda_function.transformer.arn
  description = "ARN of the transformer Lambda function"
}

output "secrets_manager_secret_name" {
  value       = aws_secretsmanager_secret.ga_credentials.name
  description = "Name of the Secrets Manager secret"
}

output "secrets_manager_secret_arn" {
  value       = aws_secretsmanager_secret.ga_credentials.arn
  description = "ARN of the Secrets Manager secret"
}

output "eventbridge_rule_name" {
  value       = aws_cloudwatch_event_rule.daily_extraction.name
  description = "Name of the EventBridge rule for daily extraction"
}

output "glue_database_name" {
  value       = aws_glue_catalog_database.analytics_db.name
  description = "Name of the Glue database"
}

output "glue_crawler_name" {
  value       = aws_glue_crawler.analytics_crawler.name
  description = "Name of the Glue crawler"
}

output "sns_topic_arn" {
  value       = aws_sns_topic.alerts.arn
  description = "ARN of the SNS topic for alerts"
}

output "cloudwatch_dashboard_url" {
  value       = "https://${var.aws_region}.console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards:name=${aws_cloudwatch_dashboard.analytics_dashboard.dashboard_name}"
  description = "URL to the CloudWatch dashboard"
}

