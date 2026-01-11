# SSH vs Personal Access Token: Which Should You Use?

Both SSH and Personal Access Tokens are ways to authenticate with GitHub, but they work differently.

## Quick Comparison

| Feature | SSH Keys | Personal Access Token |
|---------|----------|----------------------|
| **Setup** | One-time setup, then automatic | Generate token each time (or save) |
| **Security** | Very secure (public/private key pair) | Secure (but token can be copied) |
| **Convenience** | No password prompts after setup | Need to enter token each time (unless saved) |
| **Use Case** | Best for regular development | Good for CI/CD, scripts, one-time use |
| **Expiration** | Never expires (unless revoked) | Can set expiration (1-365 days) |
| **Revocation** | Remove key from GitHub | Revoke token |
| **URL Format** | `git@github.com:user/repo.git` | `https://github.com/user/repo.git` |

## SSH Keys

### How It Works
- Uses **public-key cryptography**
- You generate a **private key** (stays on your computer, secret)
- You upload a **public key** to GitHub (safe to share)
- GitHub verifies you own the private key without you sending it

### Pros ✅
- **No password prompts** after initial setup
- **Very secure** - private key never leaves your computer
- **Never expires** - set it once, use forever
- **Fast** - no need to enter credentials
- **Best for daily development**

### Cons ❌
- **One-time setup required** - need to generate keys
- **Per-machine** - need to set up on each computer
- **Can't use in browser** - only for git operations

### When to Use SSH
- ✅ Daily development work
- ✅ Multiple repositories
- ✅ You work from the same computer(s)
- ✅ You want convenience (no password prompts)

### Setup SSH (Quick Guide)

```bash
# 1. Check if you already have SSH keys
ls -la ~/.ssh/id_*.pub

# 2. If no keys, generate one
ssh-keygen -t ed25519 -C "your_email@example.com"
# Press Enter to accept defaults
# Optionally set a passphrase for extra security

# 3. Copy your public key
cat ~/.ssh/id_ed25519.pub
# Copy the entire output

# 4. Add to GitHub
# Go to: https://github.com/settings/keys
# Click "New SSH key"
# Paste your public key
# Save

# 5. Test connection
ssh -T git@github.com
# Should say: "Hi username! You've successfully authenticated..."

# 6. Change remote to SSH
git remote set-url origin git@github.com:esc-data-solutions/esc-website-analysis.git
```

## Personal Access Token (PAT)

### How It Works
- You generate a **token** (like a password) in GitHub
- You use the token as your **password** when pushing/pulling
- Token is tied to your account and specific permissions

### Pros ✅
- **Easy to generate** - just a few clicks
- **Fine-grained permissions** - choose what the token can do
- **Can expire** - set expiration for security
- **Works everywhere** - browser, CLI, CI/CD
- **Easy to revoke** - just delete the token

### Cons ❌
- **Need to enter each time** (unless saved in credential helper)
- **Can be copied/stolen** - if someone gets your token, they have access
- **Expires** - need to regenerate periodically
- **Less convenient** for daily use

### When to Use Token
- ✅ CI/CD pipelines (GitHub Actions, etc.)
- ✅ Scripts and automation
- ✅ One-time operations
- ✅ When you can't use SSH
- ✅ When you need specific scopes/permissions

### Setup Token (Quick Guide)

```bash
# 1. Generate token on GitHub
# Go to: https://github.com/settings/tokens
# Generate new token (classic)
# Select scope: "repo" (full control)
# Copy the token

# 2. Use token when pushing
git push origin main
# Username: your_github_username
# Password: paste_your_token_here

# 3. Save token (optional - so you don't have to enter each time)
git config --global credential.helper osxkeychain  # macOS
# Or
git config --global credential.helper store  # Linux/Windows
# Then enter token once, it will be saved
```

## Which Should You Use?

### For Your Current Situation (Pushing to GitHub)

**Both work!** But here's my recommendation:

#### Use **SSH** if:
- You'll be pushing/pulling regularly
- You want convenience (no password prompts)
- You're comfortable with a one-time setup

#### Use **Token** if:
- You just want to push once quickly
- You're setting up CI/CD (GitHub Actions)
- You prefer simpler setup

### For CI/CD (GitHub Actions)

**Use Personal Access Token** (or better yet, use OIDC - but that's more advanced)

GitHub Actions can use:
- Secrets (stored in GitHub repository settings)
- OIDC (most secure, no token needed)

## Security Best Practices

### SSH Keys
- ✅ Use a **passphrase** on your private key
- ✅ Don't share your **private key** (the one without `.pub`)
- ✅ Use **ed25519** algorithm (most secure)
- ✅ Rotate keys periodically (every 1-2 years)

### Personal Access Tokens
- ✅ Set **expiration** (30-90 days recommended)
- ✅ Use **minimal scopes** (only what you need)
- ✅ **Don't commit tokens** to git
- ✅ **Revoke immediately** if compromised
- ✅ Use **different tokens** for different purposes

## Examples

### Using SSH

```bash
# Remote URL
git@github.com:esc-data-solutions/esc-website-analysis.git

# Push (no password needed!)
git push origin main
```

### Using Token

```bash
# Remote URL
https://github.com/esc-data-solutions/esc-website-analysis.git

# Push (enter token as password)
git push origin main
# Username: your_username
# Password: ghp_xxxxxxxxxxxxx (your token)
```

## Switching Between SSH and HTTPS

### Switch to SSH
```bash
git remote set-url origin git@github.com:esc-data-solutions/esc-website-analysis.git
```

### Switch to HTTPS (Token)
```bash
git remote set-url origin https://github.com/esc-data-solutions/esc-website-analysis.git
```

## Troubleshooting

### SSH: "Permission denied (publickey)"
- Check if SSH key is added to GitHub
- Test connection: `ssh -T git@github.com`
- Make sure you're using the correct key

### Token: "Authentication failed"
- Check token hasn't expired
- Verify token has correct scopes
- Make sure you're using token as password, not GitHub password

## My Recommendation for You

Since you're:
- Setting up CI/CD (GitHub Actions)
- Pushing code to GitHub
- Working on a project that will need regular updates

**I recommend:**
1. **Short term**: Use **Personal Access Token** to push now (quick and easy)
2. **Long term**: Set up **SSH keys** for daily development convenience
3. **CI/CD**: Use **GitHub Secrets** (stores tokens securely for GitHub Actions)

## Quick Setup Commands

### Option 1: Use Token (Quick)
```bash
# Just push with token
git push origin main
# Enter your token when prompted
```

### Option 2: Set Up SSH (One-time, then convenient)
```bash
# Generate key
ssh-keygen -t ed25519 -C "your_email@example.com"

# Copy public key
cat ~/.ssh/id_ed25519.pub
# Add to GitHub: https://github.com/settings/keys

# Change remote to SSH
git remote set-url origin git@github.com:esc-data-solutions/esc-website-analysis.git

# Push (no password!)
git push origin main
```

## Summary

- **SSH**: Best for daily development, set once and forget
- **Token**: Best for CI/CD, scripts, quick operations
- **Both are secure** when used properly
- **For your project**: Start with token, consider SSH later for convenience

