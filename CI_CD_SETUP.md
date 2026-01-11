# CI/CD Setup Guide

This guide explains how to set up automated deployments using GitHub Actions.

## Overview

The CI/CD pipeline automatically:
- **On Pull Requests**: Runs Terraform plan and shows changes in PR comments
- **On Merge to Main**: Automatically deploys infrastructure to AWS

## Prerequisites

1. GitHub repository with this codebase
2. AWS Account with appropriate permissions
3. AWS IAM user with deployment permissions

## Step 1: Create AWS IAM User for CI/CD

Create an IAM user specifically for GitHub Actions deployments:

```bash
# Create IAM user
aws iam create-user --user-name github-actions-deployer

# Create access key
aws iam create-access-key --user-name github-actions-deployer
```

Save the Access Key ID and Secret Access Key - you'll need them for GitHub Secrets.

### Required IAM Permissions

The IAM user needs the following permissions:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:*",
        "lambda:*",
        "iam:*",
        "events:*",
        "secretsmanager:*",
        "logs:*",
        "glue:*",
        "cloudwatch:*",
        "sns:*",
        "dynamodb:*"
      ],
      "Resource": "*"
    }
  ]
}
```

**Note**: For production, use more restrictive policies with specific resource ARNs.

## Step 2: Configure GitHub Secrets

Go to your GitHub repository → Settings → Secrets and variables → Actions → New repository secret

Add the following secrets:

| Secret Name | Description | Example |
|------------|-------------|---------|
| `AWS_ACCESS_KEY_ID` | AWS access key for CI/CD user | `AKIAIOSFODNN7EXAMPLE` |
| `AWS_SECRET_ACCESS_KEY` | AWS secret key for CI/CD user | `wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY` |
| `GA4_PROPERTY_ID` | Google Analytics 4 Property ID | `123456789` |

**Optional**: If you want to use different AWS credentials for different environments, you can use GitHub Environments.

## Step 3: Set Up Terraform Backend (First Time Only)

Before the CI/CD pipeline can work, you need to set up the Terraform backend for state management.

### 3.1 Create Backend Resources

```bash
cd infrastructure/terraform

# Initialize Terraform (without backend first)
terraform init

# Create backend resources (S3 bucket and DynamoDB table)
terraform apply -target=aws_s3_bucket.terraform_state \
                -target=aws_s3_bucket_versioning.terraform_state \
                -target=aws_s3_bucket_server_side_encryption_configuration.terraform_state \
                -target=aws_s3_bucket_public_access_block.terraform_state \
                -target=aws_s3_bucket_lifecycle_configuration.terraform_state \
                -target=aws_dynamodb_table.terraform_state_lock
```

### 3.2 Configure Backend

```bash
# Copy backend example
cp backend.tf.example backend.tf

# Edit backend.tf and update with your values:
# - bucket: Use the bucket name from terraform output
# - dynamodb_table: Use the table name from terraform output
# - region: Your AWS region
```

### 3.3 Reinitialize with Backend

```bash
# Reinitialize Terraform with backend
terraform init -migrate-state

# Verify state is in S3
terraform state list
```

**Important**: After this, always use the backend. Never commit `backend.tf` to version control (it should be in `.gitignore`).

## Step 4: Test the CI/CD Pipeline

### 4.1 Create a Test Branch

```bash
git checkout -b test-ci-cd
git push origin test-ci-cd
```

### 4.2 Create a Pull Request

1. Go to GitHub and create a PR from `test-ci-cd` to `main`
2. The GitHub Actions workflow will automatically:
   - Run Terraform plan
   - Comment on the PR with the plan output

### 4.3 Merge to Main

1. Merge the PR to `main`
2. The GitHub Actions workflow will automatically:
   - Build Lambda packages
   - Run Terraform apply
   - Deploy to AWS

## Step 5: Verify Deployment

After merging to main, check:

1. **GitHub Actions**: Go to Actions tab → Check deployment status
2. **AWS Console**: Verify resources are created/updated
3. **CloudWatch Dashboard**: Check the dashboard URL from Terraform outputs

## Workflow Details

### Pull Request Workflow

When a PR is created:
1. ✅ Checkout code
2. ✅ Setup Python & Terraform
3. ✅ Build Lambda packages
4. ✅ Configure AWS credentials
5. ✅ Terraform init
6. ✅ Terraform validate
7. ✅ Terraform plan
8. ✅ Comment plan on PR

### Deployment Workflow

When PR is merged to main:
1. ✅ Checkout code
2. ✅ Setup Python & Terraform
3. ✅ Build Lambda packages
4. ✅ Configure AWS credentials
5. ✅ Terraform init
6. ✅ Terraform validate
7. ✅ Terraform plan
8. ✅ Terraform apply (auto-approve)
9. ✅ Verify deployment
10. ✅ Post deployment summary

## Troubleshooting

### Workflow Fails on Terraform Init

**Error**: `Error: Failed to get existing workspaces: AccessDenied`

**Solution**: Check AWS credentials in GitHub Secrets. Ensure IAM user has S3 and DynamoDB permissions.

### Workflow Fails on Terraform Apply

**Error**: `Error: Error acquiring the state lock`

**Solution**: Another Terraform operation is running. Wait for it to complete or manually release the lock in DynamoDB.

### Lambda Deployment Fails

**Error**: `Error: Error creating Lambda function`

**Solution**: 
- Check Lambda package size (must be < 50MB for direct upload)
- Verify IAM permissions
- Check CloudWatch logs for detailed errors

### Missing GitHub Secrets

**Error**: `Error: Secret not found`

**Solution**: Ensure all required secrets are configured in GitHub repository settings.

## Security Best Practices

1. ✅ **Use IAM roles** instead of access keys when possible (requires OIDC setup)
2. ✅ **Rotate access keys** regularly
3. ✅ **Use least privilege** IAM policies
4. ✅ **Enable MFA** on AWS account
5. ✅ **Review Terraform plans** before merging
6. ✅ **Use GitHub Environments** for different deployment stages
7. ✅ **Enable branch protection** on main branch

## Advanced: OIDC Authentication (Recommended)

For better security, use OIDC instead of access keys:

1. Create an IAM OIDC identity provider in AWS
2. Create an IAM role with trust policy for GitHub
3. Update GitHub Actions workflow to use `aws-actions/configure-aws-credentials@v4` with `role-to-assume`
4. Remove access keys from GitHub Secrets

See [AWS documentation](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_providers_create_oidc.html) for details.

## Manual Deployment (Fallback)

If CI/CD is not working, you can still deploy manually:

```bash
# Build Lambda packages
./scripts/build_lambda.sh

# Deploy with Terraform
cd infrastructure/terraform
terraform init
terraform plan
terraform apply
```

## Next Steps

1. ✅ Set up GitHub Secrets
2. ✅ Create backend resources
3. ✅ Test with a PR
4. ✅ Merge to main and verify deployment
5. ✅ Set up SNS email subscriptions for alerts
6. ✅ Configure branch protection rules

## Support

For issues:
1. Check GitHub Actions logs
2. Check CloudWatch logs
3. Review Terraform state
4. Verify IAM permissions


