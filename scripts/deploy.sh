#!/bin/bash

# Script to deploy the entire infrastructure

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "Deploying ESC Analytics infrastructure..."

# Step 1: Build Lambda packages
echo "Step 1: Building Lambda packages..."
"$SCRIPT_DIR/build_lambda.sh"

# Step 2: Deploy Terraform
echo "Step 2: Deploying Terraform infrastructure..."
cd "$PROJECT_ROOT/infrastructure/terraform"

if [ ! -f "terraform.tfvars" ]; then
    echo "ERROR: terraform.tfvars not found!"
    echo "Please copy terraform.tfvars.example to terraform.tfvars and fill in your values."
    exit 1
fi

terraform init
terraform plan
read -p "Review the plan above. Continue with apply? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    terraform apply
    echo "Deployment complete!"
else
    echo "Deployment cancelled."
    exit 0
fi

