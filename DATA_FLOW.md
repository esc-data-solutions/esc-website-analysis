# Data Flow - Google Analytics to S3 Data Lake

## High-Level Data Flow

```
┌─────────────────────────────────────────────────────────────┐
│                    GOOGLE ANALYTICS 4                       │
│              (escdatasolutions.ca website)                   │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ GA4 Reporting API
                        │ (OAuth 2.0 / Service Account)
                        │
                        ▼
┌─────────────────────────────────────────────────────────────┐
│              AWS EVENTBRIDGE (Scheduler)                     │
│  • Daily trigger: 2:00 AM UTC                               │
│  • Cron: cron(0 2 * * ? *)                                   │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ Invoke Lambda
                        │
                        ▼
┌─────────────────────────────────────────────────────────────┐
│         LAMBDA: GA Data Extractor                            │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ 1. Retrieve GA credentials from Secrets Manager     │   │
│  │ 2. Authenticate with GA4 API                         │   │
│  │ 3. Fetch previous day's data                         │   │
│  │    - Dimensions: date, country, device, page, etc.  │   │
│  │    - Metrics: sessions, users, pageviews, revenue   │   │
│  │ 4. Handle pagination for large datasets              │   │
│  │ 5. Compress JSON with gzip                           │   │
│  │ 6. Upload to S3 raw layer                            │   │
│  └──────────────────────────────────────────────────────┘   │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ Upload JSON (gzipped)
                        │
                        ▼
┌─────────────────────────────────────────────────────────────┐
│              S3 RAW LAYER                                    │
│  s3://esc-analytics-data/raw/                               │
│  ├── date=2024-01-01/                                       │
│  │   └── ga_data_20240101_020000.json.gz                   │
│  ├── date=2024-01-02/                                       │
│  │   └── ga_data_20240102_020000.json.gz                   │
│  └── ...                                                     │
│                                                              │
│  Format: JSON (gzipped)                                     │
│  Retention: 90 days → Glacier                                │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ S3 Event Notification
                        │ (ObjectCreated)
                        │
                        ▼
┌─────────────────────────────────────────────────────────────┐
│         LAMBDA: Data Transformer                             │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ 1. Receive S3 event notification                     │   │
│  │ 2. Download JSON file from S3                       │   │
│  │ 3. Decompress and parse JSON                         │   │
│  │ 4. Transform to pandas DataFrame                     │   │
│  │    - Flatten nested structures                       │   │
│  │    - Convert data types                              │   │
│  │    - Validate schema                                 │   │
│  │ 5. Convert DataFrame to Parquet                      │   │
│  │    - Columnar format (efficient)                     │   │
│  │    - Snappy compression                              │   │
│  │ 6. Upload to S3 processed layer                      │   │
│  └──────────────────────────────────────────────────────┘   │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ Upload Parquet
                        │
                        ▼
┌─────────────────────────────────────────────────────────────┐
│            S3 PROCESSED LAYER                                │
│  s3://esc-analytics-data/processed/                         │
│  ├── date=2024-01-01/                                       │
│  │   └── ga_data_20240101.parquet                         │
│  ├── date=2024-01-02/                                       │
│  │   └── ga_data_20240102.parquet                         │
│  └── ...                                                     │
│                                                              │
│  Format: Parquet (columnar, compressed)                     │
│  Partitioning: Hive-style (date=YYYY-MM-DD)                 │
│  Retention: 180 days → Glacier                              │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ (Optional) Crawl
                        │
                        ▼
┌─────────────────────────────────────────────────────────────┐
│              AWS GLUE DATA CATALOG                            │
│  Database: esc_analytics                                     │
│  Table: ga_website_analytics                                 │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ Schema: Auto-discovered from Parquet files          │   │
│  │ Partitions: date (YYYY-MM-DD)                       │   │
│  │ Location: s3://esc-analytics-data/processed/        │   │
│  └──────────────────────────────────────────────────────┘   │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ Query via SQL
                        │
                        ▼
┌─────────────────────────────────────────────────────────────┐
│              AMAZON ATHENA                                   │
│  SQL queries on S3 data                                      │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ SELECT date, country, SUM(sessions)                 │   │
│  │ FROM ga_website_analytics                            │   │
│  │ WHERE date >= '2024-01-01'                          │   │
│  │ GROUP BY date, country                              │   │
│  └──────────────────────────────────────────────────────┘   │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        │ Visualize
                        │
                        ▼
┌─────────────────────────────────────────────────────────────┐
│            AMAZON QUICKSIGHT                                  │
│  Business Intelligence Dashboards                            │
│  • Traffic analysis                                          │
│  • Geographic distribution                                   │
│  • Device breakdown                                          │
│  • Revenue trends                                            │
└─────────────────────────────────────────────────────────────┘
```

## Detailed Step-by-Step Flow

### Step 1: Scheduled Trigger (Daily at 2 AM UTC)

**EventBridge Rule:**
- Name: `esc-analytics-daily-extraction`
- Schedule: `cron(0 2 * * ? *)`
- Target: Lambda function `esc-analytics-extractor`

### Step 2: Data Extraction

**Lambda Function: `esc-analytics-extractor`**

1. **Authentication**
   - Retrieves service account JSON from AWS Secrets Manager
   - Creates GA4 API client with credentials

2. **Data Fetching**
   - Calculates date range (default: previous day)
   - Calls GA4 Reporting API with:
     - Dimensions: date, country, city, device, OS, browser, page, source, medium, campaign
     - Metrics: sessions, activeUsers, newUsers, pageViews, avgSessionDuration, bounceRate, conversions, revenue
   - Handles pagination automatically

3. **Data Storage**
   - Formats response as JSON
   - Compresses with gzip
   - Uploads to S3: `s3://esc-analytics-data/raw/date=YYYY-MM-DD/ga_data_YYYYMMDD_HHMMSS.json.gz`
   - Sets metadata: Content-Type, Content-Encoding, Encryption

**Output:**
- Raw JSON file in S3 raw layer
- CloudWatch log entry with row count and S3 key

### Step 3: Event-Driven Transformation

**S3 Event Notification:**
- Triggered when file is created in `raw/` prefix
- Event type: `s3:ObjectCreated:*`
- Target: Lambda function `esc-analytics-transformer`

**Lambda Function: `esc-analytics-transformer`**

1. **Data Retrieval**
   - Receives S3 event with bucket and key
   - Downloads JSON file from S3
   - Decompresses gzip content
   - Parses JSON

2. **Data Transformation**
   - Converts nested JSON structure to flat DataFrame
   - Maps dimensions and metrics to columns
   - Converts data types:
     - Date strings → datetime
     - Numeric strings → float
     - Text → string
   - Handles missing values

3. **Parquet Conversion**
   - Converts DataFrame to Apache Parquet format
   - Uses Snappy compression
   - Preserves schema information

4. **Storage**
   - Uploads to S3: `s3://esc-analytics-data/processed/date=YYYY-MM-DD/ga_data_YYYYMMDD.parquet`
   - Sets metadata: Content-Type, Encryption

**Output:**
- Parquet file in S3 processed layer
- CloudWatch log entry with transformation stats

### Step 4: Schema Discovery (Optional)

**AWS Glue Crawler:**
- Scheduled or manual trigger
- Scans S3 processed layer
- Discovers schema from Parquet files
- Updates Data Catalog with:
  - Table schema
  - Partition information
  - Location mapping

**Result:**
- Table available in Athena
- Queryable via SQL

### Step 5: Analytics & Reporting

**Amazon Athena:**
- Query engine for S3 data
- Uses Glue Data Catalog for schema
- SQL interface
- Pay-per-query pricing

**Amazon QuickSight:**
- Connects to Athena or S3
- Creates interactive dashboards
- Automated report generation
- ML-powered insights

## Data Formats

### Raw Layer (JSON)
```json
{
  "dimension_headers": ["date", "country", "deviceCategory"],
  "metric_headers": ["sessions", "activeUsers"],
  "rows": [
    {
      "dimension_values": ["20240101", "United States", "desktop"],
      "metric_values": ["150", "120"]
    }
  ],
  "row_count": 1,
  "metadata": {
    "currency_code": "USD",
    "time_zone": "America/New_York"
  }
}
```

### Processed Layer (Parquet)
```
date       | country        | deviceCategory | sessions | activeUsers
-----------|----------------|----------------|----------|------------
2024-01-01 | United States  | desktop        | 150      | 120
2024-01-01 | Canada         | mobile         | 75       | 60
```

## Error Handling

### Retry Logic
- **Lambda Extractor**: Built-in retry for API failures
- **Lambda Transformer**: S3 event retries automatically
- **EventBridge**: Retries failed invocations

### Monitoring
- CloudWatch Logs for all Lambda executions
- CloudWatch Metrics for:
  - Invocation count
  - Error rate
  - Duration
  - Throttles

### Alerts
- CloudWatch Alarms for:
  - Lambda errors > threshold
  - Missing daily data
  - S3 storage anomalies

## Performance Considerations

### Lambda Configuration
- **Extractor**: 512 MB memory, 5 min timeout
- **Transformer**: 1024 MB memory, 5 min timeout
- Auto-scaling based on load

### S3 Optimization
- Compression: gzip (raw), Snappy (Parquet)
- Partitioning: By date for efficient queries
- Lifecycle policies: Move to cheaper storage tiers

### Query Optimization
- Parquet format: Columnar storage, efficient scans
- Partitioning: Prune partitions in queries
- Column projection: Only read needed columns

## Cost Breakdown

| Service | Usage | Estimated Cost |
|---------|-------|----------------|
| Lambda | 60 invocations/month | $0.20 |
| S3 Storage | 1 GB/month | $0.023 |
| S3 Requests | 1000 requests/month | $0.005 |
| EventBridge | 30 rules/month | $0.00 (free tier) |
| Glue Crawler | 5 min/day | $0.11 |
| Athena | 10 GB scanned/month | $0.50 |
| **Total** | | **~$0.85/month** |

*Costs scale with data volume and query frequency*

