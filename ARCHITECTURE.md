# Google Analytics to S3 Data Lake Architecture

## Overview
This document describes the AWS-based architecture for ingesting Google Analytics data from escdatasolutions.ca into an S3 data lake.

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                        Google Analytics API                      │
│                    (escdatasolutions.ca data)                    │
└────────────────────────────┬────────────────────────────────────┘
                              │
                              │ OAuth 2.0 / Service Account
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    AWS Lambda Function                          │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  Google Analytics Data Extractor                         │  │
│  │  - Fetches data via GA4 Reporting API                    │  │
│  │  - Handles pagination                                    │  │
│  │  - Error handling & retries                              │  │
│  └──────────────────────────────────────────────────────────┘  │
└────────────────────────────┬────────────────────────────────────┘
                              │
                              │ Raw JSON data
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Amazon S3 - Raw Layer                        │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  s3://esc-analytics-data/raw/                            │  │
│  │  ├── date=2024-01-01/                                    │  │
│  │  │   └── ga_data_20240101_123456.json                    │  │
│  │  ├── date=2024-01-02/                                    │  │
│  │  └── ...                                                  │  │
│  └──────────────────────────────────────────────────────────┘  │
└────────────────────────────┬────────────────────────────────────┘
                              │
                              │ S3 Event Notification
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    AWS Lambda - Transform                        │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  Data Transformer                                        │  │
│  │  - Flattens nested JSON                                  │  │
│  │  - Validates schema                                      │  │
│  │  - Converts to Parquet format                            │  │
│  └──────────────────────────────────────────────────────────┘  │
└────────────────────────────┬────────────────────────────────────┘
                              │
                              │ Parquet files
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                  Amazon S3 - Processed Layer                     │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  s3://esc-analytics-data/processed/                      │  │
│  │  ├── date=2024-01-01/                                    │  │
│  │  │   └── ga_data_20240101.parquet                        │  │
│  │  └── ...                                                  │  │
│  └──────────────────────────────────────────────────────────┘  │
└────────────────────────────┬────────────────────────────────────┘
                              │
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│              AWS Glue Data Catalog                               │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  Table: ga_website_analytics                             │  │
│  │  - Schema definition                                     │  │
│  │  - Partitioned by date                                   │  │
│  └──────────────────────────────────────────────────────────┘  │
└────────────────────────────┬────────────────────────────────────┘
                              │
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│              Amazon Athena / QuickSight                          │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  Analytics & Reporting                                   │  │
│  │  - SQL queries on S3 data                                │  │
│  │  - Business intelligence dashboards                       │  │
│  └──────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│                    Orchestration Layer                           │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  AWS EventBridge (Scheduler)                             │  │
│  │  - Daily trigger at 2 AM UTC                            │  │
│  │  - Triggers extraction Lambda                            │  │
│  │                                                          │  │
│  │  AWS Step Functions (Optional)                          │  │
│  │  - Complex workflows                                    │  │
│  │  - Error handling & retries                              │  │
│  └──────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

## Components

### 1. Data Ingestion Layer

#### AWS Lambda (Extractor)
- **Runtime**: Python 3.11
- **Function**: Fetches data from Google Analytics 4 (GA4) Reporting API
- **Triggers**: 
  - EventBridge (scheduled daily)
  - Manual invocation via API/Console
- **Output**: Raw JSON files to S3 raw layer
- **Libraries**: 
  - `google-analytics-data` (GA4 API client)
  - `boto3` (AWS SDK)

### 2. Storage Layer

#### Amazon S3 - Raw Layer
- **Bucket**: `esc-analytics-data`
- **Path**: `raw/date={YYYY-MM-DD}/`
- **Format**: JSON (compressed with gzip)
- **Retention**: 90 days (move to Glacier after)
- **Lifecycle Policy**: 
  - Transition to Standard-IA after 30 days
  - Transition to Glacier after 90 days

#### Amazon S3 - Processed Layer
- **Bucket**: `esc-analytics-data`
- **Path**: `processed/date={YYYY-MM-DD}/`
- **Format**: Parquet (columnar, compressed)
- **Partitioning**: By date (Hive-style partitioning)
- **Benefits**: 
  - Faster queries
  - Lower storage costs
  - Schema evolution support

### 3. Data Processing Layer

#### AWS Lambda (Transformer)
- **Runtime**: Python 3.11
- **Function**: Transforms raw JSON to Parquet
- **Trigger**: S3 event notification (when file lands in raw/)
- **Processing**:
  - Schema validation
  - Data type conversion
  - Flattening nested structures
  - Partitioning by date

#### AWS Glue
- **Crawler**: Auto-discovers schema from S3
- **Data Catalog**: Stores table metadata
- **ETL Jobs** (Optional): For complex transformations

### 4. Orchestration Layer

#### AWS EventBridge
- **Schedule**: Daily at 2:00 AM UTC
- **Target**: Lambda function (extractor)
- **Rule**: `ga-daily-ingestion-rule`

#### AWS Step Functions (Optional)
- **Use Case**: Complex multi-step workflows
- **Features**: 
  - Error handling
  - Retry logic
  - Parallel processing
  - State management

### 5. Analytics Layer

#### Amazon Athena
- **Purpose**: SQL queries on S3 data
- **Integration**: Uses Glue Data Catalog
- **Cost**: Pay per query

#### Amazon QuickSight
- **Purpose**: Business intelligence dashboards
- **Data Source**: Athena or direct S3 connection
- **Features**: 
  - Interactive dashboards
  - Automated reports
  - ML insights

## Data Flow

### Daily Ingestion Flow

1. **EventBridge Trigger** (2 AM UTC daily)
   - Triggers Lambda extractor function

2. **Data Extraction**
   - Lambda authenticates with Google Analytics API
   - Fetches previous day's data
   - Handles pagination for large datasets
   - Writes raw JSON to S3 raw layer

3. **Data Transformation**
   - S3 event triggers transformation Lambda
   - Reads raw JSON from S3
   - Transforms to Parquet format
   - Writes to S3 processed layer

4. **Schema Discovery**
   - Glue Crawler runs (scheduled or triggered)
   - Updates Data Catalog with new partitions

5. **Data Availability**
   - Data available in Athena for querying
   - QuickSight dashboards auto-refresh

## Security

### IAM Roles & Policies
- **Lambda Execution Role**: 
  - Read/write access to S3 bucket
  - CloudWatch Logs permissions
  - Secrets Manager access (for GA credentials)

### Secrets Management
- **AWS Secrets Manager**: Stores Google Analytics credentials
  - Service account JSON key
  - OAuth tokens (if using OAuth)

### Network Security
- **VPC** (Optional): Lambda in VPC for additional security
- **VPC Endpoints**: For S3 access without internet gateway

### Data Encryption
- **S3**: Server-side encryption (SSE-S3 or SSE-KMS)
- **In Transit**: TLS/SSL for all API calls

## Cost Optimization

1. **S3 Lifecycle Policies**: Move old data to cheaper storage tiers
2. **Lambda**: Right-size memory and timeout
3. **Parquet Format**: Reduces storage and query costs
4. **Partitioning**: Reduces data scanned in queries
5. **Athena**: Use columnar format and partitions to minimize costs

## Monitoring & Alerting

### CloudWatch Metrics
- Lambda invocations, errors, duration
- S3 object counts and sizes
- Glue crawler/job status

### CloudWatch Alarms
- Lambda errors > threshold
- Data ingestion failures
- S3 storage size anomalies

### CloudWatch Logs
- Lambda execution logs
- Error tracking
- Performance metrics

## Scalability

- **Lambda**: Auto-scales based on triggers
- **S3**: Unlimited storage
- **Athena**: Handles petabyte-scale queries
- **Partitioning**: Enables parallel processing

## Disaster Recovery

- **S3 Cross-Region Replication**: Optional backup to secondary region
- **Versioning**: Enable S3 versioning for data recovery
- **Backup**: Regular snapshots of Glue Data Catalog

## Next Steps

1. Set up AWS infrastructure (see `infrastructure/` directory)
2. Configure Google Analytics API access
3. Deploy Lambda functions
4. Set up EventBridge schedules
5. Configure Glue Data Catalog
6. Create QuickSight dashboards

