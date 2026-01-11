terraform {
  required_version = ">= 1.5.0"
  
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

# S3 Bucket for data lake
resource "aws_s3_bucket" "analytics_data" {
  bucket = var.s3_bucket_name

  tags = {
    Name        = "ESC Analytics Data Lake"
    Environment = var.environment
    Project     = "esc-website-analysis"
  }
}

# Enable versioning
resource "aws_s3_bucket_versioning" "analytics_data" {
  bucket = aws_s3_bucket.analytics_data.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Enable encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "analytics_data" {
  bucket = aws_s3_bucket.analytics_data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Block public access
resource "aws_s3_bucket_public_access_block" "analytics_data" {
  bucket = aws_s3_bucket.analytics_data.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Lifecycle policy for cost optimization
resource "aws_s3_bucket_lifecycle_configuration" "analytics_data" {
  bucket = aws_s3_bucket.analytics_data.id

  rule {
    id     = "raw-data-lifecycle"
    status = "Enabled"

    filter {
      prefix = "raw/"
    }

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 90
      storage_class = "GLACIER"
    }

    expiration {
      days = 365
    }
  }

  rule {
    id     = "processed-data-lifecycle"
    status = "Enabled"

    filter {
      prefix = "processed/"
    }

    transition {
      days          = 60
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 180
      storage_class = "GLACIER"
    }
  }
}

# IAM Role for Lambda Extractor
resource "aws_iam_role" "lambda_extractor_role" {
  name = "${var.project_name}-extractor-role"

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

  tags = {
    Name = "${var.project_name}-extractor-role"
  }
}

# IAM Policy for Lambda Extractor
resource "aws_iam_role_policy" "lambda_extractor_policy" {
  name = "${var.project_name}-extractor-policy"
  role = aws_iam_role.lambda_extractor_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject"
        ]
        Resource = "${aws_s3_bucket.analytics_data.arn}/raw/*"
      },
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = aws_secretsmanager_secret.ga_credentials.arn
      }
    ]
  })
}

# IAM Role for Lambda Transformer
resource "aws_iam_role" "lambda_transformer_role" {
  name = "${var.project_name}-transformer-role"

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

  tags = {
    Name = "${var.project_name}-transformer-role"
  }
}

# IAM Policy for Lambda Transformer
resource "aws_iam_role_policy" "lambda_transformer_policy" {
  name = "${var.project_name}-transformer-policy"
  role = aws_iam_role.lambda_transformer_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject"
        ]
        Resource = "${aws_s3_bucket.analytics_data.arn}/raw/*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject"
        ]
        Resource = "${aws_s3_bucket.analytics_data.arn}/processed/*"
      }
    ]
  })
}

# Secrets Manager for GA credentials
resource "aws_secretsmanager_secret" "ga_credentials" {
  name        = var.ga_secret_name
  description = "Google Analytics service account credentials"

  tags = {
    Name = var.ga_secret_name
  }
}

# EventBridge Rule for daily extraction
resource "aws_cloudwatch_event_rule" "daily_extraction" {
  name                = "${var.project_name}-daily-extraction"
  description         = "Trigger GA data extraction daily at 2 AM UTC"
  schedule_expression = "cron(0 2 * * ? *)"

  tags = {
    Name = "${var.project_name}-daily-extraction"
  }
}

# EventBridge Target (Lambda will be added after deployment)
resource "aws_cloudwatch_event_target" "lambda_extractor" {
  rule      = aws_cloudwatch_event_rule.daily_extraction.name
  target_id = "TriggerLambdaExtractor"
  arn       = aws_lambda_function.extractor.arn
}

# Permission for EventBridge to invoke Lambda
resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.extractor.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.daily_extraction.arn
}

# S3 Event Notification for Transformer Lambda
resource "aws_s3_bucket_notification" "raw_layer_notification" {
  bucket = aws_s3_bucket.analytics_data.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.transformer.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "raw/"
    filter_suffix       = ".json.gz"
  }

  depends_on = [aws_lambda_permission.allow_s3_invoke]
}

# Permission for S3 to invoke Transformer Lambda
resource "aws_lambda_permission" "allow_s3_invoke" {
  statement_id  = "AllowExecutionFromS3Bucket"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.transformer.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.analytics_data.arn
}

# CloudWatch Log Groups
resource "aws_cloudwatch_log_group" "extractor_logs" {
  name              = "/aws/lambda/${var.project_name}-extractor"
  retention_in_days = 14

  tags = {
    Name = "${var.project_name}-extractor-logs"
  }
}

resource "aws_cloudwatch_log_group" "transformer_logs" {
  name              = "/aws/lambda/${var.project_name}-transformer"
  retention_in_days = 14

  tags = {
    Name = "${var.project_name}-transformer-logs"
  }
}

# Outputs
output "s3_bucket_name" {
  value       = aws_s3_bucket.analytics_data.id
  description = "Name of the S3 bucket for analytics data"
}

output "lambda_extractor_arn" {
  value       = aws_lambda_function.extractor.arn
  description = "ARN of the extractor Lambda function"
}

output "lambda_transformer_arn" {
  value       = aws_lambda_function.transformer.arn
  description = "ARN of the transformer Lambda function"
}

output "secrets_manager_arn" {
  value       = aws_secretsmanager_secret.ga_credentials.arn
  description = "ARN of the Secrets Manager secret for GA credentials"
}

