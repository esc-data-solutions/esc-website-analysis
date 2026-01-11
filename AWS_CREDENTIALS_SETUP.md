# How to Get AWS Access Keys for CI/CD

This guide shows you how to create AWS access keys for your GitHub Actions CI/CD pipeline.

## Method 1: Using AWS Console (Recommended for Beginners)

### Step 1: Sign in to AWS Console

1. Go to [AWS Console](https://console.aws.amazon.com/)
2. Sign in with your AWS account

### Step 2: Navigate to IAM

1. In the AWS Console, search for "IAM" in the top search bar
2. Click on **IAM** (Identity and Access Management)

### Step 3: Create a New IAM User

1. In the left sidebar, click **Users**
2. Click **Create user** button (top right)
3. Enter a username: `github-actions-deployer` (or any name you prefer)
4. Click **Next**

### Step 4: Set Permissions

**Option A: Attach Policies Directly (Quick Setup)**

1. Select **Attach policies directly**
2. Search for and select these policies:
   - `PowerUserAccess` (for full access, good for testing)
   - OR create a custom policy (see below for production)

3. Click **Next**

**Option B: Create Custom Policy (Recommended for Production)**

1. Click **Create policy**
2. Click **JSON** tab
3. Paste this policy (adjust resource ARNs as needed):

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:*",
        "lambda:*",
        "iam:GetRole",
        "iam:PassRole",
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

4. Click **Next**
5. Name it: `GitHubActionsDeployPolicy`
6. Click **Create policy**
7. Go back to user creation and attach this policy

### Step 5: Create the User

1. Review your settings
2. Click **Create user**

### Step 6: Create Access Key

1. Click on the newly created user (`github-actions-deployer`)
2. Click on the **Security credentials** tab
3. Scroll down to **Access keys** section
4. Click **Create access key**

### Step 7: Choose Use Case

1. Select **Application running outside AWS** (for GitHub Actions)
2. Check the confirmation box
3. Click **Next**

### Step 8: Save Your Credentials

**⚠️ IMPORTANT: Save these immediately - you won't be able to see the secret key again!**

You'll see:
- **Access key ID**: `AKIAIOSFODNN7EXAMPLE` (starts with `AKIA`)
- **Secret access key**: `wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY` (long string)

**Do this now:**
1. Click **Download .csv file** to save them securely
2. OR copy both values to a secure location (password manager, etc.)
3. Click **Done**

### Step 9: Add to GitHub Secrets

1. Go to your GitHub repository
2. Click **Settings** → **Secrets and variables** → **Actions**
3. Click **New repository secret**
4. Add two secrets:

   **Secret 1:**
   - Name: `AWS_ACCESS_KEY_ID`
   - Value: Paste your Access key ID
   - Click **Add secret**

   **Secret 2:**
   - Name: `AWS_SECRET_ACCESS_KEY`
   - Value: Paste your Secret access key
   - Click **Add secret**

## Method 2: Using AWS CLI

If you have AWS CLI installed and configured:

```bash
# Create IAM user
aws iam create-user --user-name github-actions-deployer

# Attach PowerUserAccess policy (for testing)
aws iam attach-user-policy \
  --user-name github-actions-deployer \
  --policy-arn arn:aws:iam::aws:policy/PowerUserAccess

# Create access key
aws iam create-access-key --user-name github-actions-deployer
```

The output will look like:
```json
{
    "AccessKey": {
        "UserName": "github-actions-deployer",
        "AccessKeyId": "AKIAIOSFODNN7EXAMPLE",
        "Status": "Active",
        "SecretAccessKey": "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY",
        "CreateDate": "2024-01-01T00:00:00Z"
    }
}
```

**Save the `AccessKeyId` and `SecretAccessKey` values!**

## Method 3: Using AWS Console with OIDC (Most Secure - Advanced)

For better security, you can use OIDC instead of access keys:

1. Create an OIDC identity provider in IAM
2. Create an IAM role with trust policy for GitHub
3. Update GitHub Actions workflow to use `role-to-assume`

See [AWS Documentation](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_providers_create_oidc.html) for details.

## Security Best Practices

### ✅ DO:
- Use a dedicated IAM user for CI/CD (not your personal account)
- Use least privilege policies (only grant necessary permissions)
- Rotate access keys regularly (every 90 days)
- Store keys in GitHub Secrets (never commit to code)
- Use OIDC if possible (more secure than access keys)
- Enable MFA on your AWS root account

### ❌ DON'T:
- Don't use your root AWS account credentials
- Don't commit access keys to git
- Don't share keys in chat/email
- Don't use overly permissive policies in production
- Don't forget to rotate keys

## Verify Your Setup

After adding secrets to GitHub, test the workflow:

1. Create a test branch:
   ```bash
   git checkout -b test-credentials
   git push origin test-credentials
   ```

2. Create a Pull Request

3. Check GitHub Actions tab - the workflow should run

4. If it fails with "AccessDenied", check:
   - IAM user has correct permissions
   - Access keys are correct in GitHub Secrets
   - AWS region matches your configuration

## Troubleshooting

### Error: "AccessDenied" in GitHub Actions

**Possible causes:**
1. IAM user doesn't have required permissions
2. Access keys are incorrect in GitHub Secrets
3. Policy is too restrictive

**Solution:**
- Verify IAM user has `PowerUserAccess` or custom policy with required permissions
- Double-check secret names in GitHub (case-sensitive)
- Test credentials locally: `aws sts get-caller-identity`

### Error: "InvalidAccessKeyId"

**Possible causes:**
1. Access key ID is incorrect
2. Access key was deleted

**Solution:**
- Create a new access key
- Update GitHub Secret with new key

### Error: "SignatureDoesNotMatch"

**Possible causes:**
1. Secret access key is incorrect
2. Secret has extra spaces/newlines

**Solution:**
- Copy secret key again (make sure no extra characters)
- Update GitHub Secret

## Testing Credentials Locally

Before adding to GitHub, test your credentials:

```bash
# Configure AWS CLI with new credentials
aws configure --profile github-actions
# Enter: Access Key ID, Secret Access Key, Region, Output format

# Test access
aws sts get-caller-identity --profile github-actions

# Should return your IAM user details
```

## Next Steps

After setting up credentials:

1. ✅ Add `AWS_ACCESS_KEY_ID` to GitHub Secrets
2. ✅ Add `AWS_SECRET_ACCESS_KEY` to GitHub Secrets
3. ✅ Add `GA4_PROPERTY_ID` to GitHub Secrets (if not already done)
4. ✅ Test the CI/CD pipeline with a PR
5. ✅ Review the deployment in GitHub Actions

## Additional Resources

- [AWS IAM User Guide](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_users.html)
- [GitHub Secrets Documentation](https://docs.github.com/en/actions/security-guides/encrypted-secrets)
- [AWS Security Best Practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html)


