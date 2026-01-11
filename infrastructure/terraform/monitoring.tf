# CloudWatch Alarms and Monitoring

# SNS Topic for alerts
resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-alerts"

  tags = {
    Name        = "${var.project_name}-alerts"
    Environment = var.environment
    Project     = "esc-website-analysis"
  }
}

# CloudWatch Alarm: Lambda Extractor Errors
resource "aws_cloudwatch_metric_alarm" "extractor_errors" {
  alarm_name          = "${var.project_name}-extractor-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "This metric monitors Lambda extractor errors"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    FunctionName = aws_lambda_function.extractor.function_name
  }

  tags = {
    Name = "${var.project_name}-extractor-errors-alarm"
  }
}

# CloudWatch Alarm: Lambda Transformer Errors
resource "aws_cloudwatch_metric_alarm" "transformer_errors" {
  alarm_name          = "${var.project_name}-transformer-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "This metric monitors Lambda transformer errors"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    FunctionName = aws_lambda_function.transformer.function_name
  }

  tags = {
    Name = "${var.project_name}-transformer-errors-alarm"
  }
}

# CloudWatch Alarm: Lambda Extractor Duration (warns if too slow)
resource "aws_cloudwatch_metric_alarm" "extractor_duration" {
  alarm_name          = "${var.project_name}-extractor-duration"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "Duration"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Average"
  threshold           = 240000  # 4 minutes (80% of 5 min timeout)
  alarm_description   = "This metric monitors Lambda extractor execution duration"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  treat_missing_data  = "notBreaching"

  dimensions = {
    FunctionName = aws_lambda_function.extractor.function_name
  }

  tags = {
    Name = "${var.project_name}-extractor-duration-alarm"
  }
}

# CloudWatch Alarm: Missing Daily Data (checks if extractor didn't run)
resource "aws_cloudwatch_metric_alarm" "missing_daily_data" {
  alarm_name          = "${var.project_name}-missing-daily-data"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Invocations"
  namespace           = "AWS/Lambda"
  period              = 86400  # 24 hours
  statistic           = "Sum"
  threshold           = 1
  alarm_description   = "This metric monitors if daily data extraction didn't run"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  treat_missing_data  = "breaching"

  dimensions = {
    FunctionName = aws_lambda_function.extractor.function_name
  }

  tags = {
    Name = "${var.project_name}-missing-daily-data-alarm"
  }
}

# CloudWatch Alarm: S3 Bucket Size (warns if storage grows unexpectedly)
resource "aws_cloudwatch_metric_alarm" "s3_bucket_size" {
  alarm_name          = "${var.project_name}-s3-bucket-size"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "BucketSizeBytes"
  namespace           = "AWS/S3"
  period              = 86400  # 24 hours
  statistic           = "Average"
  threshold           = 10737418240  # 10 GB (adjust based on expected growth)
  alarm_description   = "This metric monitors S3 bucket storage size"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  treat_missing_data  = "notBreaching"

  dimensions = {
    BucketName  = aws_s3_bucket.analytics_data.id
    StorageType = "StandardStorage"
  }

  tags = {
    Name = "${var.project_name}-s3-bucket-size-alarm"
  }
}

# CloudWatch Dashboard
resource "aws_cloudwatch_dashboard" "analytics_dashboard" {
  dashboard_name = "${var.project_name}-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/Lambda", "Invocations", { "stat" : "Sum", "label" : "Extractor Invocations" }, { "FunctionName" : aws_lambda_function.extractor.function_name }],
            ["AWS/Lambda", "Invocations", { "stat" : "Sum", "label" : "Transformer Invocations" }, { "FunctionName" : aws_lambda_function.transformer.function_name }],
            [".", "Errors", { "stat" : "Sum", "label" : "Extractor Errors" }, { "FunctionName" : aws_lambda_function.extractor.function_name }],
            [".", "Errors", { "stat" : "Sum", "label" : "Transformer Errors" }, { "FunctionName" : aws_lambda_function.transformer.function_name }]
          ]
          period = 300
          stat   = "Sum"
          region = var.aws_region
          title  = "Lambda Invocations and Errors"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/Lambda", "Duration", { "stat" : "Average", "label" : "Extractor Duration" }, { "FunctionName" : aws_lambda_function.extractor.function_name }],
            ["AWS/Lambda", "Duration", { "stat" : "Average", "label" : "Transformer Duration" }, { "FunctionName" : aws_lambda_function.transformer.function_name }]
          ]
          period = 300
          stat   = "Average"
          region = var.aws_region
          title  = "Lambda Execution Duration"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 12
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/S3", "BucketSizeBytes", { "stat" : "Average", "label" : "Bucket Size" }, { "BucketName" : aws_s3_bucket.analytics_data.id, "StorageType" : "StandardStorage" }],
            [".", "NumberOfObjects", { "stat" : "Average", "label" : "Number of Objects" }, { "BucketName" : aws_s3_bucket.analytics_data.id, "StorageType" : "AllStorageTypes" }]
          ]
          period = 86400
          stat   = "Average"
          region = var.aws_region
          title  = "S3 Storage Metrics"
        }
      }
    ]
  })
}


