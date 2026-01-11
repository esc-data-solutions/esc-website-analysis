variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "esc-analytics"
}

variable "s3_bucket_name" {
  description = "Name of the S3 bucket for analytics data"
  type        = string
  default     = "esc-analytics-data"
}

variable "ga_secret_name" {
  description = "Name of the Secrets Manager secret for GA credentials"
  type        = string
  default     = "ga-service-account-key"
}

variable "ga4_property_id" {
  description = "Google Analytics 4 Property ID"
  type        = string
  sensitive   = true
}

variable "lambda_extractor_timeout" {
  description = "Timeout for extractor Lambda function (seconds)"
  type        = number
  default     = 300
}

variable "lambda_extractor_memory" {
  description = "Memory for extractor Lambda function (MB)"
  type        = number
  default     = 512
}

variable "lambda_transformer_timeout" {
  description = "Timeout for transformer Lambda function (seconds)"
  type        = number
  default     = 300
}

variable "lambda_transformer_memory" {
  description = "Memory for transformer Lambda function (MB)"
  type        = number
  default     = 1024
}

variable "lambda_extractor_zip_path" {
  description = "Path to the extractor Lambda deployment package"
  type        = string
  default     = "../lambda/extractor/deployment.zip"
}

variable "lambda_transformer_zip_path" {
  description = "Path to the transformer Lambda deployment package"
  type        = string
  default     = "../lambda/transformer/deployment.zip"
}

