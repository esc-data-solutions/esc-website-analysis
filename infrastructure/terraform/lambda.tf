# Lambda function for data extraction
resource "aws_lambda_function" "extractor" {
  filename         = var.lambda_extractor_zip_path
  function_name    = "${var.project_name}-extractor"
  role            = aws_iam_role.lambda_extractor_role.arn
  handler         = "lambda_function.lambda_handler"
  runtime         = "python3.11"
  timeout         = var.lambda_extractor_timeout
  memory_size     = var.lambda_extractor_memory

  environment {
    variables = {
      S3_BUCKET       = aws_s3_bucket.analytics_data.id
      S3_RAW_PREFIX   = "raw/"
      GA_SECRET_NAME  = aws_secretsmanager_secret.ga_credentials.name
      GA4_PROPERTY_ID = var.ga4_property_id
    }
  }

  depends_on = [
    aws_iam_role_policy.lambda_extractor_policy,
    aws_cloudwatch_log_group.extractor_logs
  ]

  tags = {
    Name = "${var.project_name}-extractor"
  }
}

# Lambda function for data transformation
resource "aws_lambda_function" "transformer" {
  filename         = var.lambda_transformer_zip_path
  function_name    = "${var.project_name}-transformer"
  role            = aws_iam_role.lambda_transformer_role.arn
  handler         = "lambda_function.lambda_handler"
  runtime         = "python3.11"
  timeout         = var.lambda_transformer_timeout
  memory_size     = var.lambda_transformer_memory

  environment {
    variables = {
      S3_BUCKET          = aws_s3_bucket.analytics_data.id
      S3_RAW_PREFIX      = "raw/"
      S3_PROCESSED_PREFIX = "processed/"
    }
  }

  depends_on = [
    aws_iam_role_policy.lambda_transformer_policy,
    aws_cloudwatch_log_group.transformer_logs
  ]

  tags = {
    Name = "${var.project_name}-transformer"
  }
}

