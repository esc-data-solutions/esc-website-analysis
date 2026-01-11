# Setup Guide - Google Analytics to S3 Data Lake

This guide walks you through setting up the complete data pipeline for ingesting Google Analytics data into AWS S3.

## Prerequisites

1. **AWS Account** with appropriate permissions
2. **AWS CLI** installed and configured (`aws configure`)
3. **Terraform** >= 1.5.0 installed
4. **Python** 3.11+ installed
5. **Google Cloud Project** with:
   - Google Analytics 4 (GA4) property for escdatasolutions.ca
   - Analytics Data API enabled
   - Service Account created with GA4 Viewer access

## Step 1: Google Analytics Setup

### 1.1 Create Service Account

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Select or create a project
3. Navigate to **IAM & Admin** > **Service Accounts**
4. Click **Create Service Account**
5. Fill in details:
   - Name: `ga-data-extractor`
   - Description: `Service account for GA4 data extraction`
6. Click **Create and Continue**
7. Skip role assignment (click **Continue**)
8. Click **Done**

### 1.2 Create and Download Key

1. Click on the created service account
2. Go to **Keys** tab
3. Click **Add Key** > **Create new key**
4. Select **JSON** format
5. Download the JSON key file (save it securely, e.g., `~/Downloads/ga-service-account-key.json`)

### 1.3 Grant GA4 Access

1. Go to [Google Analytics](https://analytics.google.com/)
2. Select your GA4 property for escdatasolutions.ca
3. Click **Admin** (gear icon)
4. Under **Property**, click **Property access management**
5. Click **+** to add user
6. Enter the service account email (found in the JSON key file, field: `client_email`)
7. Select role: **Viewer**
8. Click **Add**

### 1.4 Get GA4 Property ID

1. In Google Analytics, go to **Admin**
2. Under **Property**, click **Property Settings**
3. Copy the **Property ID** (numeric, e.g., `123456789`)

## Step 2: AWS Setup

### 2.1 Configure AWS CLI

```bash
aws configure
```

Enter your:
- AWS Access Key ID
- AWS Secret Access Key
- Default region (e.g., `us-east-1`)
- Default output format (e.g., `json`)

### 2.2 Store GA Credentials in Secrets Manager

```bash
cd ~/Desktop/ethanji/esc-website-analysis
chmod +x scripts/setup_ga_secret.sh
./scripts/setup_ga_secret.sh ga-service-account-key ~/Downloads/ga-service-account-key.json
```

Replace the path with your actual JSON key file path.

## Step 3: Configure Terraform

### 3.1 Create terraform.tfvars

```bash
cd infrastructure/terraform
cp terraform.tfvars.example terraform.tfvars
```

### 3.2 Edit terraform.tfvars

Open `terraform.tfvars` and update:

```hcl
aws_region = "us-east-1"  # Your preferred AWS region
environment = "prod"
project_name = "esc-analytics"
s3_bucket_name = "esc-analytics-data-<your-unique-suffix>"  # Must be globally unique
ga_secret_name = "ga-service-account-key"
ga4_property_id = "YOUR_GA4_PROPERTY_ID"  # From Step 1.4
```

**Important**: S3 bucket names must be globally unique. Add a unique suffix to avoid conflicts.

## Step 4: Build and Deploy

### 4.1 Build Lambda Packages

```bash
cd ~/Desktop/ethanji/esc-website-analysis
chmod +x scripts/build_lambda.sh
./scripts/build_lambda.sh
```

This will:
- Install Python dependencies
- Create deployment ZIP files for both Lambda functions

### 4.2 Deploy Infrastructure

```bash
chmod +x scripts/deploy.sh
./scripts/deploy.sh
```

This will:
- Build Lambda packages (if not already done)
- Initialize Terraform
- Show you a plan of what will be created
- Ask for confirmation before applying

**Expected resources:**
- S3 bucket for data lake
- 2 Lambda functions (extractor and transformer)
- IAM roles and policies
- EventBridge rule for daily scheduling
- Secrets Manager secret (if not already created)
- CloudWatch log groups

## Step 5: Verify Deployment

### 5.1 Check S3 Bucket

```bash
aws s3 ls s3://esc-analytics-data-<your-suffix>/
```

Should show empty (or just created).

### 5.2 Test Lambda Functions

**Test Extractor:**
```bash
aws lambda invoke \
  --function-name esc-analytics-extractor \
  --payload '{"date": "2024-01-01"}' \
  response.json

cat response.json
```

**Check S3 for raw data:**
```bash
aws s3 ls s3://esc-analytics-data-<your-suffix>/raw/ --recursive
```

**Check CloudWatch Logs:**
```bash
aws logs tail /aws/lambda/esc-analytics-extractor --follow
```

### 5.3 Verify EventBridge Schedule

```bash
aws events describe-rule --name esc-analytics-daily-extraction
```

Should show a cron schedule: `cron(0 2 * * ? *)` (2 AM UTC daily)

## Step 6: Set Up AWS Glue (Optional but Recommended)

### 6.1 Create Glue Crawler

```bash
aws glue create-crawler \
  --name esc-analytics-crawler \
  --role arn:aws:iam::<your-account-id>:role/AWSGlueServiceRole \
  --database-name esc_analytics \
  --targets '{"S3Targets": [{"Path": "s3://esc-analytics-data-<your-suffix>/processed/"}]}' \
  --schema-change-policy '{"UpdateBehavior": "UPDATE_IN_DATABASE", "DeleteBehavior": "LOG"}'
```

### 6.2 Run Crawler

```bash
aws glue start-crawler --name esc-analytics-crawler
```

### 6.3 Query with Athena

1. Go to [Amazon Athena Console](https://console.aws.amazon.com/athena/)
2. Select database: `esc_analytics`
3. Run query:
```sql
SELECT * FROM ga_website_analytics 
WHERE date = '2024-01-01' 
LIMIT 10;
```

## Troubleshooting

### Lambda Function Errors

**Check logs:**
```bash
aws logs tail /aws/lambda/esc-analytics-extractor --follow
aws logs tail /aws/lambda/esc-analytics-transformer --follow
```

**Common issues:**
- **Permission denied**: Check IAM roles and policies
- **Secret not found**: Verify secret name in Secrets Manager
- **GA API error**: Check service account has GA4 access
- **S3 access denied**: Verify bucket name and IAM permissions

### Terraform Errors

**Common issues:**
- **Bucket name already exists**: Change `s3_bucket_name` in terraform.tfvars
- **Invalid credentials**: Run `aws configure` again
- **Region mismatch**: Ensure region in terraform.tfvars matches AWS CLI config

### Google Analytics API Errors

**Common issues:**
- **403 Forbidden**: Service account needs GA4 Viewer access
- **Property not found**: Verify GA4 Property ID is correct
- **API not enabled**: Enable Analytics Data API in Google Cloud Console

## Next Steps

1. **Set up QuickSight** for dashboards (optional)
2. **Configure alerts** in CloudWatch for failures
3. **Set up data retention policies** (already configured in Terraform)
4. **Create custom metrics** in GA4 if needed
5. **Schedule Glue Crawler** to run after data ingestion

## Cost Monitoring

Monitor costs in AWS Cost Explorer:
- Lambda invocations
- S3 storage and requests
- Athena queries
- Glue crawler runs

Expected monthly cost: **$5-10** for typical website traffic.

## Security Best Practices

1. ✅ Credentials stored in Secrets Manager (encrypted)
2. ✅ S3 bucket encryption enabled
3. ✅ IAM roles with least privilege
4. ✅ No public access to S3 bucket
5. ✅ CloudWatch Logs for audit trail

## Support

For issues or questions:
1. Check CloudWatch Logs
2. Review Terraform outputs
3. Verify IAM permissions
4. Test GA API access manually

