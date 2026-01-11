# ESC Website Analytics - Google Analytics to S3 Data Lake

This project ingests Google Analytics data from escdatasolutions.ca into an AWS S3 data lake for analytics and reporting.

## Project Structure

```
esc-website-analysis/
├── ARCHITECTURE.md          # Architecture documentation
├── README.md                # This file
├── SETUP_ANALYSIS.md        # Setup analysis and gap assessment
├── CI_CD_SETUP.md          # CI/CD pipeline setup guide
├── .github/
│   └── workflows/
│       └── deploy.yml      # GitHub Actions CI/CD workflow
├── infrastructure/          # Infrastructure as Code
│   └── terraform/          # Terraform configurations
│       ├── main.tf         # Core infrastructure
│       ├── lambda.tf       # Lambda functions
│       ├── glue.tf         # AWS Glue resources
│       ├── monitoring.tf   # CloudWatch alarms & dashboards
│       ├── backend-resources.tf  # Terraform state backend
│       └── backend.tf.example     # Backend config template
├── lambda/                  # Lambda functions
│   ├── extractor/          # GA data extraction
│   └── transformer/        # Data transformation
├── scripts/                 # Utility scripts
└── requirements.txt         # Python dependencies
```

## Quick Start

### Prerequisites

1. AWS Account with appropriate permissions
2. Google Analytics 4 property for escdatasolutions.ca
3. Google Cloud Project with Analytics Data API enabled
4. Service Account with GA4 access
5. GitHub repository (for CI/CD)

### Setup Steps

1. **Configure Google Analytics API**
   - Create service account in Google Cloud Console
   - Download JSON key file
   - Grant GA4 access to service account email

2. **Set Up Terraform Backend** (First time only)
   ```bash
   cd infrastructure/terraform
   terraform init
   # Create backend resources
   terraform apply -target=aws_s3_bucket.terraform_state \
                   -target=aws_dynamodb_table.terraform_state_lock
   # Configure backend (see backend.tf.example)
   cp backend.tf.example backend.tf
   # Edit backend.tf with your values
   terraform init -migrate-state
   ```

3. **Store GA Credentials in AWS Secrets Manager**
   ```bash
   aws secretsmanager create-secret \
     --name ga-service-account-key \
     --secret-string file://path/to/service-account-key.json
   ```

4. **Set Up CI/CD** (Recommended)
   - See [CI_CD_SETUP.md](./CI_CD_SETUP.md) for detailed instructions
   - Configure GitHub Secrets (AWS credentials, GA4 property ID)
   - Push to main branch → automatic deployment

5. **Manual Deployment** (Alternative)
   ```bash
   ./scripts/deploy.sh
   ```

6. **Verify Deployment**
   - EventBridge rule runs daily at 2:00 AM UTC
   - Check CloudWatch dashboard for monitoring
   - Subscribe to SNS topic for alerts

## Architecture

See [ARCHITECTURE.md](./ARCHITECTURE.md) for detailed architecture documentation.

## Data Flow

1. **EventBridge** triggers Lambda extractor daily
2. **Lambda Extractor** fetches GA4 data and writes to S3 raw layer
3. **S3 Event** triggers Lambda transformer
4. **Lambda Transformer** converts JSON to Parquet and writes to processed layer
5. **Glue Crawler** updates Data Catalog
6. **Athena/QuickSight** queries the data

## Features

- ✅ **Automated CI/CD**: GitHub Actions automatically deploys on merge to main
- ✅ **Infrastructure as Code**: Complete Terraform setup for all AWS resources
- ✅ **State Management**: Remote Terraform state with S3 + DynamoDB locking
- ✅ **Data Catalog**: AWS Glue automatically discovers and catalogs data
- ✅ **Monitoring & Alerts**: CloudWatch alarms and dashboards
- ✅ **Cost Optimized**: S3 lifecycle policies, efficient data formats

## Monitoring

- **CloudWatch Logs**: `/aws/lambda/esc-analytics-extractor` and `/aws/lambda/esc-analytics-transformer`
- **CloudWatch Metrics**: Lambda invocations, errors, duration
- **CloudWatch Dashboard**: Pre-configured dashboard (see Terraform outputs)
- **CloudWatch Alarms**: 
  - Lambda errors
  - Missing daily data
  - S3 storage size anomalies
- **SNS Notifications**: Subscribe to alerts topic for email/SMS notifications

## Cost Estimation

- **Lambda**: ~$0.20/month (assuming 30 invocations/month)
- **S3 Storage**: ~$0.023/GB/month (Standard tier)
- **S3 Requests**: ~$0.005 per 1000 requests
- **Athena**: $5/TB scanned
- **Glue**: $0.44/DPU-hour (crawler runs ~5 min/day)

Total estimated: **$5-10/month** for typical website traffic

## Security

- GA credentials stored in AWS Secrets Manager
- IAM roles with least privilege access
- S3 bucket encryption enabled
- VPC endpoints for private S3 access (optional)

## Documentation

- [ARCHITECTURE.md](./ARCHITECTURE.md) - Detailed architecture documentation
- [DATA_FLOW.md](./DATA_FLOW.md) - Data flow diagrams and explanations
- [SETUP_GUIDE.md](./SETUP_GUIDE.md) - Step-by-step setup instructions
- [CI_CD_SETUP.md](./CI_CD_SETUP.md) - CI/CD pipeline setup guide
- [SETUP_ANALYSIS.md](./SETUP_ANALYSIS.md) - Setup analysis and gap assessment

## Troubleshooting

See [SETUP_GUIDE.md](./SETUP_GUIDE.md) for common issues and solutions.

For CI/CD issues, see [CI_CD_SETUP.md](./CI_CD_SETUP.md).

