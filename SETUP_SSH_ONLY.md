# Using Only SSH for GitHub

Yes, you can use **only SSH** for GitHub! It's actually preferred by many developers.

## Quick Setup (5 minutes)

### Step 1: Check if You Already Have SSH Keys

```bash
ls -la ~/.ssh/id_*.pub
```

If you see files like `id_ed25519.pub` or `id_rsa.pub`, you already have SSH keys! Skip to Step 3.

### Step 2: Generate SSH Key (if you don't have one)

```bash
# Generate a new SSH key
ssh-keygen -t ed25519 -C "your_email@example.com"
```

**What to do:**
- Press **Enter** to accept default file location (`~/.ssh/id_ed25519`)
- **Optionally** set a passphrase (recommended for security)
  - Press Enter for no passphrase (less secure but more convenient)
  - Or enter a passphrase (more secure, need to enter it each time)

**Example:**
```bash
$ ssh-keygen -t ed25519 -C "ethan@example.com"
Generating public/private ed25519 key pair.
Enter file in which to save the key (/Users/ethanji/.ssh/id_ed25519): [Press Enter]
Enter passphrase (empty for no passphrase): [Press Enter or type a passphrase]
Enter same passphrase again: [Press Enter or type same passphrase]
Your identification has been saved in /Users/ethanji/.ssh/id_ed25519
Your public key has been saved in /Users/ethanji/.ssh/id_ed25519.pub
```

### Step 3: Copy Your Public Key

```bash
# Copy your public key to clipboard (macOS)
pbcopy < ~/.ssh/id_ed25519.pub

# Or display it to copy manually
cat ~/.ssh/id_ed25519.pub
```

**Copy the entire output** - it looks like:
```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI... your_email@example.com
```

### Step 4: Add SSH Key to GitHub

1. Go to: **https://github.com/settings/keys**
2. Click **New SSH key** (green button)
3. **Title**: Give it a name (e.g., "MacBook Pro" or "Work Laptop")
4. **Key**: Paste your public key (the one you copied)
5. Click **Add SSH key**

### Step 5: Test SSH Connection

```bash
ssh -T git@github.com
```

**First time**, you'll see:
```
The authenticity of host 'github.com' can't be established.
Are you sure you want to continue connecting (yes/no/[fingerprint])? 
```
Type **yes** and press Enter.

**Success message:**
```
Hi ethan-ji-esc! You've successfully authenticated, but GitHub does not provide shell access.
```

### Step 6: Change Remote to SSH

```bash
cd /Users/ethanji/esc-website-analysis

# Change remote from HTTPS to SSH
git remote set-url origin git@github.com:esc-data-solutions/esc-website-analysis.git

# Verify
git remote -v
```

You should see:
```
origin  git@github.com:esc-data-solutions/esc-website-analysis.git (fetch)
origin  git@github.com:esc-data-solutions/esc-website-analysis.git (push)
```

### Step 7: Push Using SSH (No Password!)

```bash
# Add files
git add .

# Commit
git commit -m "Add CI/CD pipeline, AWS Glue, monitoring, and documentation"

# Push - NO PASSWORD NEEDED!
git push -u origin main
```

That's it! No password prompts! 🎉

## Complete One-Time Setup Script

Here's everything in one go:

```bash
# 1. Generate SSH key (if needed)
ssh-keygen -t ed25519 -C "your_email@example.com"
# Press Enter for defaults

# 2. Copy public key
pbcopy < ~/.ssh/id_ed25519.pub  # macOS
# Or: cat ~/.ssh/id_ed25519.pub  # Then copy manually

# 3. Add to GitHub (go to https://github.com/settings/keys)

# 4. Test connection
ssh -T git@github.com
# Type "yes" if prompted

# 5. Change remote to SSH
cd /Users/ethanji/esc-website-analysis
git remote set-url origin git@github.com:esc-data-solutions/esc-website-analysis.git

# 6. Push
git add .
git commit -m "Add CI/CD pipeline and infrastructure"
git push -u origin main
```

## Benefits of Using Only SSH

✅ **No password prompts** - Push/pull without entering credentials  
✅ **More secure** - Private key never leaves your computer  
✅ **Faster** - No need to enter credentials each time  
✅ **Works everywhere** - Same key works for all your repositories  
✅ **Never expires** - Set it once, use forever  

## For CI/CD (GitHub Actions)

**Note**: GitHub Actions doesn't use your personal SSH key. It uses:
- **GitHub Secrets** (stores tokens/credentials securely)
- **OIDC** (most secure, no credentials needed)

So you'll still need to set up GitHub Secrets for CI/CD, but for your local development, SSH is perfect!

## Troubleshooting

### "Permission denied (publickey)"

**Solution:**
1. Make sure you added the **public key** (`.pub` file) to GitHub, not the private key
2. Test connection: `ssh -T git@github.com`
3. Check if key is loaded: `ssh-add -l`

### "Host key verification failed"

**Solution:**
```bash
ssh-keyscan github.com >> ~/.ssh/known_hosts
```

### "Could not resolve hostname github.com"

**Solution:**
- Check your internet connection
- Try: `ping github.com`

### Key Not Working

**Solution:**
```bash
# Add key to SSH agent
ssh-add ~/.ssh/id_ed25519

# Test again
ssh -T git@github.com
```

## Multiple SSH Keys (Advanced)

If you have multiple GitHub accounts or want separate keys:

```bash
# Generate key with custom name
ssh-keygen -t ed25519 -C "work@example.com" -f ~/.ssh/id_ed25519_work

# Add to SSH config
cat >> ~/.ssh/config << EOF
Host github-work
    HostName github.com
    User git
    IdentityFile ~/.ssh/id_ed25519_work
EOF

# Use custom host
git remote set-url origin git@github-work:esc-data-solutions/esc-website-analysis.git
```

## Summary

**Yes, you can use only SSH!** It's actually the preferred method for local development.

- ✅ Set up once
- ✅ No passwords ever again
- ✅ More secure
- ✅ More convenient

Just remember: For **GitHub Actions CI/CD**, you'll still use **GitHub Secrets** (not your personal SSH key), but that's automatic once you set up the secrets in the repository settings.

