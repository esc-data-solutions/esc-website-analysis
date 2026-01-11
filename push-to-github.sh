#!/bin/bash

# Script to update remote and push to GitHub
# Run this script: ./push-to-github.sh

set -e

echo "🚀 Pushing to GitHub repository: esc-data-solutions/esc-website-analysis"
echo ""

# Step 1: Update remote URL
echo "📝 Step 1: Updating remote URL..."
git remote set-url origin https://github.com/esc-data-solutions/esc-website-analysis.git

# Step 2: Verify remote
echo "✅ Step 2: Verifying remote..."
git remote -v
echo ""

# Step 3: Check status
echo "📊 Step 3: Checking git status..."
git status
echo ""

# Step 4: Add all files
echo "➕ Step 4: Adding all files..."
git add .
echo ""

# Step 5: Commit
echo "💾 Step 5: Committing changes..."
git commit -m "Add CI/CD pipeline, AWS Glue resources, CloudWatch monitoring, and documentation" || echo "No changes to commit or already committed"
echo ""

# Step 6: Push
echo "🚀 Step 6: Pushing to GitHub..."
echo "⚠️  You'll be prompted for GitHub credentials:"
echo "   - Username: Your GitHub username"
echo "   - Password: Use a Personal Access Token (not your GitHub password)"
echo ""
git push -u origin main

echo ""
echo "✅ Done! Check your repository at: https://github.com/esc-data-solutions/esc-website-analysis"

