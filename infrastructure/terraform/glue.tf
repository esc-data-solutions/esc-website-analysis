# AWS Glue Resources for Data Catalog

# IAM Role for Glue Service
resource "aws_iam_role" "glue_service_role" {
  name = "${var.project_name}-glue-service-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "glue.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-glue-service-role"
  }
}

# IAM Policy for Glue Service Role
resource "aws_iam_role_policy" "glue_service_policy" {
  name = "${var.project_name}-glue-service-policy"
  role = aws_iam_role.glue_service_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.analytics_data.arn,
          "${aws_s3_bucket.analytics_data.arn}/*"
        ]
      },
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
          "glue:*"
        ]
        Resource = "*"
      }
    ]
  })
}

# Attach AWS managed policy for Glue
resource "aws_iam_role_policy_attachment" "glue_service_policy" {
  role       = aws_iam_role.glue_service_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

# Glue Database
resource "aws_glue_catalog_database" "analytics_db" {
  name        = "esc_analytics"
  description = "Database for ESC website analytics data"

  tags = {
    Name        = "esc-analytics-database"
    Environment = var.environment
    Project     = "esc-website-analysis"
  }
}

# Glue Crawler
resource "aws_glue_crawler" "analytics_crawler" {
  database_name = aws_glue_catalog_database.analytics_db.name
  name          = "${var.project_name}-crawler"
  role          = aws_iam_role.glue_service_role.arn

  s3_target {
    path = "s3://${aws_s3_bucket.analytics_data.id}/processed/"
  }

  schema_change_policy {
    delete_behavior = "LOG"
    update_behavior = "UPDATE_IN_DATABASE"
  }

  configuration = jsonencode({
    Version = 1.0
    Grouping = {
      TableLevelConfiguration = 2
    }
    CrawlerOutput = {
      Partitions = {
        AddOrUpdateBehavior = "InheritFromTable"
      }
    }
  })

  tags = {
    Name        = "${var.project_name}-crawler"
    Environment = var.environment
    Project     = "esc-website-analysis"
  }
}

# EventBridge Rule to trigger Glue Crawler after transformer completes
resource "aws_cloudwatch_event_rule" "trigger_crawler" {
  name        = "${var.project_name}-trigger-crawler"
  description = "Trigger Glue Crawler after data transformation completes"

  event_pattern = jsonencode({
    source      = ["aws.s3"]
    detail-type = ["Object Created"]
    detail = {
      bucket = {
        name = [aws_s3_bucket.analytics_data.id]
      }
      object = {
        key = [{
          prefix = "processed/"
          suffix = ".parquet"
        }]
      }
    }
  })

  tags = {
    Name = "${var.project_name}-trigger-crawler"
  }
}

# EventBridge Target for Glue Crawler
resource "aws_cloudwatch_event_target" "crawler_target" {
  rule      = aws_cloudwatch_event_rule.trigger_crawler.name
  target_id = "TriggerGlueCrawler"
  arn       = aws_glue_crawler.analytics_crawler.arn
  role_arn  = aws_iam_role.eventbridge_glue_role.arn
}

# IAM Role for EventBridge to trigger Glue Crawler
resource "aws_iam_role" "eventbridge_glue_role" {
  name = "${var.project_name}-eventbridge-glue-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "events.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-eventbridge-glue-role"
  }
}

# IAM Policy for EventBridge to start Glue Crawler
resource "aws_iam_role_policy" "eventbridge_glue_policy" {
  name = "${var.project_name}-eventbridge-glue-policy"
  role = aws_iam_role.eventbridge_glue_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "glue:StartCrawler"
        ]
        Resource = aws_glue_crawler.analytics_crawler.arn
      }
    ]
  })
}


