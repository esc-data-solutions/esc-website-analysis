#!/bin/bash

# Script to build Lambda deployment packages

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "Building Lambda deployment packages..."

# Build extractor Lambda
echo "Building extractor Lambda..."
cd "$PROJECT_ROOT/lambda/extractor"
rm -f deployment.zip
pip install -r requirements.txt -t . --upgrade
zip -r deployment.zip . -x "*.pyc" "__pycache__/*" "*.git*" "*.md" "requirements.txt" "deployment.zip"

# Build transformer Lambda
echo "Building transformer Lambda..."
cd "$PROJECT_ROOT/lambda/transformer"
rm -f deployment.zip
pip install -r requirements.txt -t . --upgrade
zip -r deployment.zip . -x "*.pyc" "__pycache__/*" "*.git*" "*.md" "requirements.txt" "deployment.zip"

echo "Build complete! Deployment packages created:"
echo "  - $PROJECT_ROOT/lambda/extractor/deployment.zip"
echo "  - $PROJECT_ROOT/lambda/transformer/deployment.zip"

