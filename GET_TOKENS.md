# Get Your Slack Tokens - TL;DR

**Quick version** - Full details in [SLACK_SETUP.md](SLACK_SETUP.md)

---

## Where to Get Each Token

### 1. SLACK_BOT_TOKEN (xoxb-...)

```
1. Go to: https://api.slack.com/apps
2. Click your app → "OAuth & Permissions"
3. Look for: "Bot User OAuth Token"
4. Click "Copy"
5. Paste into .env as SLACK_BOT_TOKEN
```

**What it looks like:**
```
xoxb-1234567890123-1234567890123-abcdefghijklmnopqrstuvwxyz
```

---

### 2. SLACK_APP_TOKEN (xapp-...)

```
1. Go to: https://api.slack.com/apps
2. Click your app → "Socket Mode"
3. Toggle "Enable Socket Mode" ON
4. Click "Generate" for app-level token
5. Copy the token (starts with xapp-)
6. Paste into .env as SLACK_APP_TOKEN
```

**What it looks like:**
```
xapp-1-A01234567890-1234567890123-abcdefghijklmnopqrstuvwxyzABCDEFG...
```

---

### 3. SLACK_CHANNEL_ID (C...)

```
1. Open Slack app (desktop or web)
2. Go to your channel
3. Right-click channel name → "View channel details"
4. Scroll to bottom
5. Copy "Channel ID"
6. Paste into .env as SLACK_CHANNEL_ID
```

**What it looks like:**
```
C01234567890
```

---

## Quick Setup Commands

```bash
# 1. Open .env file
nano .env

# 2. Add your tokens (no quotes!)
SLACK_BOT_TOKEN=xoxb-your-token-here
SLACK_APP_TOKEN=xapp-your-token-here
SLACK_CHANNEL_ID=C01234567890

# 3. Save and check configuration
bun run check-env

# 4. Start the bridge
bun src/bridge.ts
```

---

## Common Mistakes

❌ **Don't do this:**
```bash
SLACK_BOT_TOKEN="xoxb-..."     # No quotes!
SLACK_BOT_TOKEN = xoxb-...     # No spaces around =
SLACK_BOT_TOKEN=xoxb-...       # Don't wrap to new line
  some-more-text
```

✅ **Do this:**
```bash
SLACK_BOT_TOKEN=xoxb-1234567890123-1234567890123-abcdefghijklmnopqrstuvwxyz
```

---

## Verify Your Setup

Run this to check if your .env is correct:

```bash
bun run check-env
```

Expected output:
```
✓ SLACK_BOT_TOKEN: Valid (56 chars)
✓ SLACK_APP_TOKEN: Valid (92 chars)  
✓ SLACK_CHANNEL_ID: Valid (C01234567890)
✅ Configuration looks good!
```

---

## Still Confused?

See the full guide with screenshots: **[SLACK_SETUP.md](SLACK_SETUP.md)**

Or check Slack's official docs:
- https://api.slack.com/authentication/token-types
- https://api.slack.com/apis/connections/socket

---

## Quick Test

Once .env is configured:

```bash
# Terminal 1: Start bridge
bun src/bridge.ts

# Should show:
# ✓ Configuration validated
# ✓ Connected to Slack via Socket Mode
# ✅ Bridge is ready!

# Terminal 2: Test it
bun run test:manual

# Reply in Slack → see it work!
```

---

**Need help?** Open an issue or check [SLACK_SETUP.md](SLACK_SETUP.md) for detailed steps.
