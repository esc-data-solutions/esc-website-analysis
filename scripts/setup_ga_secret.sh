#!/bin/bash

# Script to store Google Analytics service account credentials in AWS Secrets Manager

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

SECRET_NAME="${1:-ga-service-account-key}"
KEY_FILE="${2:-}"

if [ -z "$KEY_FILE" ]; then
    echo "Usage: $0 [SECRET_NAME] [PATH_TO_SERVICE_ACCOUNT_JSON]"
    echo ""
    echo "Example:"
    echo "  $0 ga-service-account-key ~/Downloads/service-account-key.json"
    exit 1
fi

if [ ! -f "$KEY_FILE" ]; then
    echo "Error: File not found: $KEY_FILE"
    exit 1
fi

echo "Storing GA credentials in AWS Secrets Manager..."
echo "Secret name: $SECRET_NAME"
echo "Key file: $KEY_FILE"
echo ""

# Check if secret already exists
if aws secretsmanager describe-secret --secret-id "$SECRET_NAME" &>/dev/null; then
    read -p "Secret already exists. Update it? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        aws secretsmanager update-secret \
            --secret-id "$SECRET_NAME" \
            --secret-string "file://$KEY_FILE"
        echo "Secret updated successfully!"
    else
        echo "Cancelled."
        exit 0
    fi
else
    aws secretsmanager create-secret \
        --name "$SECRET_NAME" \
        --description "Google Analytics service account credentials" \
        --secret-string "file://$KEY_FILE"
    echo "Secret created successfully!"
fi

echo ""
echo "Next steps:"
echo "1. Verify the secret: aws secretsmanager get-secret-value --secret-id $SECRET_NAME"
echo "2. Deploy the infrastructure: ./scripts/deploy.sh"

