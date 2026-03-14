# How to Get Your .env Variables

## Quick Answer

You need to create a Slack app and get 3 tokens. Here's exactly how:

---

## 🎯 The 3 Tokens You Need

```bash
SLACK_BOT_TOKEN=xoxb-...      # From: OAuth & Permissions page
SLACK_APP_TOKEN=xapp-...      # From: Socket Mode page
SLACK_CHANNEL_ID=C...         # From: Right-click channel in Slack
```

---

## 📋 Step-by-Step

### 1. Create Slack App (2 minutes)

```
https://api.slack.com/apps
→ Create New App
→ From scratch
→ Name: "OpenCode Bridge"
→ Pick your workspace
→ Create App
```

### 2. Get SLACK_APP_TOKEN (1 minute)

```
In your app:
→ Socket Mode (left sidebar)
→ Enable Socket Mode: ON
→ Generate Token
→ Copy token (starts with xapp-)
```

Add to .env:
```bash
SLACK_APP_TOKEN=xapp-1-A01234567890-1234567890123-abcdefg...
```

### 3. Get SLACK_BOT_TOKEN (2 minutes)

```
In your app:
→ OAuth & Permissions (left sidebar)
→ Add Bot Token Scopes:
   - chat:write
   - channels:read
→ Install to Workspace
→ Allow
→ Copy "Bot User OAuth Token" (starts with xoxb-)
```

Add to .env:
```bash
SLACK_BOT_TOKEN=xoxb-1234567890123-1234567890123-abcdefg...
```

### 4. Enable Events (1 minute)

```
In your app:
→ Event Subscriptions (left sidebar)
→ Enable Events: ON
→ Subscribe to bot events:
   - message.channels
→ Save Changes
```

### 5. Get SLACK_CHANNEL_ID (30 seconds)

```
In Slack app:
→ Go to your channel
→ Right-click channel name
→ View channel details
→ Scroll to bottom
→ Copy Channel ID (starts with C)
```

Add to .env:
```bash
SLACK_CHANNEL_ID=C01234567890
```

### 6. Invite Bot to Channel (30 seconds)

```
In your Slack channel:
Type: @OpenCode Bridge
→ Click "Invite to Channel"
```

---

## ✅ Verify Configuration

```bash
# Check if all tokens are correct
bun run check-env

# Should show:
# ✓ SLACK_BOT_TOKEN: Valid
# ✓ SLACK_APP_TOKEN: Valid
# ✓ SLACK_CHANNEL_ID: Valid
# ✅ Configuration looks good!
```

---

## 🧪 Test It

```bash
# Terminal 1: Start bridge
bun src/bridge.ts

# Should see:
# ✓ Connected to Slack via Socket Mode
# ✅ Bridge is ready!

# Terminal 2: Send test
bun run test:manual

# Reply in Slack → see it work!
```

---

## 📚 More Details

- **Quick guide**: [GET_TOKENS.md](GET_TOKENS.md)
- **Detailed guide**: [SLACK_SETUP.md](SLACK_SETUP.md)
- **Full testing**: [QUICKSTART.md](QUICKSTART.md)
- **Start here**: [START_HERE.md](START_HERE.md)

---

## 🆘 Having Issues?

```bash
# Check what's wrong
bun run check-env

# See detailed troubleshooting
cat SLACK_SETUP.md
```

Common issues:
- ❌ Tokens too short → copied incorrectly, use Copy button
- ❌ Bot token invalid → re-copy from OAuth & Permissions
- ❌ Channel not found → bot not invited to channel
- ❌ No messages appear → check Event Subscriptions enabled

---

**Total time: ~7 minutes** ⏱️

**Start here: https://api.slack.com/apps** 🚀
