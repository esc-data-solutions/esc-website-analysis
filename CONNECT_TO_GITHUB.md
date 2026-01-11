# How to Connect Your Local Repository to GitHub

This guide shows you how to connect your local repository on your desktop to an existing GitHub repository.

## Scenario 1: You Have an Existing GitHub Repository

If you already have a GitHub repository and want to connect your local folder to it:

### Step 1: Initialize Git (if not already done)

```bash
cd /Users/ethanji/esc-website-analysis
git init
```

### Step 2: Add All Files

```bash
git add .
```

### Step 3: Make Initial Commit

```bash
git commit -m "Initial commit: Add ESC website analytics project"
```

### Step 4: Add GitHub Remote

Replace `YOUR_USERNAME` and `YOUR_REPO_NAME` with your actual GitHub username and repository name:

```bash
git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO_NAME.git
```

**Example:**
```bash
git remote add origin https://github.com/ethanji/esc-website-analysis.git
```

### Step 5: Verify Remote

```bash
git remote -v
```

You should see:
```
origin  https://github.com/YOUR_USERNAME/YOUR_REPO_NAME.git (fetch)
origin  https://github.com/YOUR_USERNAME/YOUR_REPO_NAME.git (push)
```

### Step 6: Push to GitHub

**If the GitHub repo is empty:**
```bash
git branch -M main
git push -u origin main
```

**If the GitHub repo already has content:**
```bash
# First, pull and merge any existing content
git pull origin main --allow-unrelated-histories

# Resolve any conflicts if they occur, then:
git push -u origin main
```

## Scenario 2: You Need to Create a New GitHub Repository

If you don't have a GitHub repository yet:

### Step 1: Create Repository on GitHub

1. Go to [GitHub.com](https://github.com)
2. Click the **+** icon (top right) → **New repository**
3. Repository name: `esc-website-analysis` (or your preferred name)
4. Description: "Google Analytics to S3 Data Lake"
5. Choose **Public** or **Private**
6. **DO NOT** initialize with README, .gitignore, or license (you already have files)
7. Click **Create repository**

### Step 2: Connect Local Repository

After creating the repo, GitHub will show you commands. Use these:

```bash
cd /Users/ethanji/esc-website-analysis

# Initialize git (if not done)
git init

# Add all files
git add .

# Commit
git commit -m "Initial commit: Add ESC website analytics project"

# Add remote (replace with your repo URL)
git remote add origin https://github.com/YOUR_USERNAME/esc-website-analysis.git

# Push to GitHub
git branch -M main
git push -u origin main
```

## Scenario 3: Repository Already Exists But Remote is Wrong

If you already have a git repository but the remote is incorrect:

### Check Current Remote

```bash
git remote -v
```

### Update Remote URL

```bash
# Remove old remote
git remote remove origin

# Add correct remote
git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO_NAME.git

# Verify
git remote -v
```

## Scenario 4: You Have Changes to Push

If you've made changes and want to push them:

```bash
# Check status
git status

# Add changes
git add .

# Commit changes
git commit -m "Add CI/CD pipeline and infrastructure improvements"

# Push to GitHub
git push origin main
```

## Authentication Methods

### Option 1: HTTPS with Personal Access Token (Recommended)

1. Create a Personal Access Token:
   - GitHub → Settings → Developer settings → Personal access tokens → Tokens (classic)
   - Generate new token (classic)
   - Select scopes: `repo` (full control of private repositories)
   - Copy the token

2. When pushing, use the token as password:
   ```bash
   git push origin main
   # Username: YOUR_GITHUB_USERNAME
   # Password: YOUR_PERSONAL_ACCESS_TOKEN
   ```

### Option 2: SSH (More Secure)

1. Generate SSH key (if you don't have one):
   ```bash
   ssh-keygen -t ed25519 -C "your_email@example.com"
   ```

2. Add SSH key to GitHub:
   - Copy public key: `cat ~/.ssh/id_ed25519.pub`
   - GitHub → Settings → SSH and GPG keys → New SSH key
   - Paste and save

3. Change remote to SSH:
   ```bash
   git remote set-url origin git@github.com:YOUR_USERNAME/YOUR_REPO_NAME.git
   ```

4. Push:
   ```bash
   git push origin main
   ```

## Complete Example Workflow

Here's a complete example assuming you're starting fresh:

```bash
# Navigate to your project
cd /Users/ethanji/esc-website-analysis

# Initialize git repository
git init

# Add all files
git add .

# Create initial commit
git commit -m "Initial commit: ESC website analytics project with CI/CD"

# Add GitHub remote (replace with your actual repo URL)
git remote add origin https://github.com/YOUR_USERNAME/esc-website-analysis.git

# Set main branch
git branch -M main

# Push to GitHub
git push -u origin main
```

## Troubleshooting

### Error: "remote origin already exists"

**Solution:**
```bash
# Remove existing remote
git remote remove origin

# Add correct remote
git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO_NAME.git
```

### Error: "failed to push some refs"

**Solution:**
```bash
# Pull first, then push
git pull origin main --allow-unrelated-histories
git push origin main
```

### Error: "authentication failed"

**Solutions:**
1. Use Personal Access Token instead of password
2. Or set up SSH keys
3. Or use GitHub CLI: `gh auth login`

### Error: "repository not found"

**Solutions:**
1. Check repository name is correct
2. Check you have access to the repository
3. Verify your GitHub username is correct

### Error: "refusing to merge unrelated histories"

**Solution:**
```bash
git pull origin main --allow-unrelated-histories
```

## Verify Your Setup

After pushing, verify everything worked:

1. **Check GitHub**: Go to your repository on GitHub - you should see all your files
2. **Check remote**: `git remote -v` should show your GitHub URL
3. **Check status**: `git status` should show "Your branch is up to date with 'origin/main'"

## Next Steps

After connecting to GitHub:

1. ✅ Set up GitHub Secrets (AWS credentials, GA4 property ID)
2. ✅ Test the CI/CD pipeline with a PR
3. ✅ Set up branch protection rules
4. ✅ Add collaborators if needed

## Quick Reference

```bash
# Initialize repository
git init

# Add files
git add .

# Commit
git commit -m "Your commit message"

# Add remote
git remote add origin https://github.com/USERNAME/REPO.git

# Push
git push -u origin main

# Check status
git status

# Check remote
git remote -v
```


