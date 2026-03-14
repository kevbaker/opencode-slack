# Quick Start Guide

Get opencode-slack-bridge running in under 5 minutes.

---

## Prerequisites Checklist

- ✅ Bun installed (auto-installed by setup script)
- ✅ OpenCode installed (checked by setup script)
- ✅ Slack workspace where you're admin
- ⏳ Slack app configured (see below)

---

## Step 1: Setup Project (Already Done! ✅)

```bash
# This was already run:
./scripts/setup.sh
```

**What it did:**
- Installed Bun runtime
- Installed all dependencies
- Created `.env` file from template
- Set up OpenCode tools directory

---

## Step 2: Create Slack App (5 minutes)

### A. Create App

1. Go to https://api.slack.com/apps
2. Click **"Create New App"** → **"From scratch"**
3. Name: `OpenCode Bridge`
4. Select your workspace
5. Click **"Create App"**

### B. Enable Socket Mode

1. In left sidebar, click **"Socket Mode"**
2. Toggle **"Enable Socket Mode"** to ON
3. Give token a name: `Socket Mode Token`
4. Click **"Generate"**
5. **Copy the token** (starts with `xapp-`)
6. Save it - you'll add it to `.env` in Step 3

### C. Add Bot Scopes

1. In left sidebar, click **"OAuth & Permissions"**
2. Scroll to **"Scopes"** → **"Bot Token Scopes"**
3. Click **"Add an OAuth Scope"** and add:
   - `chat:write` (send messages)
   - `channels:read` (access channel info)

### D. Install App to Workspace

1. Scroll to top of **"OAuth & Permissions"** page
2. Click **"Install to Workspace"**
3. Click **"Allow"**
4. **Copy the Bot Token** (starts with `xoxb-`)

### E. Subscribe to Events

1. In left sidebar, click **"Event Subscriptions"**
2. Toggle **"Enable Events"** to ON
3. Under **"Subscribe to bot events"**, add:
   - `message.channels` (for public channels)
   - OR `message.groups` (for private channels)
4. Click **"Save Changes"**

### F. Get Channel ID

1. Open Slack app (desktop or web)
2. Go to the channel where you want questions sent
3. Right-click the channel name → **"View channel details"**
4. Scroll down, copy the **Channel ID** (starts with `C`)

---

## Step 3: Configure Environment

Edit `.env` file with your Slack tokens:

```bash
# Open in your editor
nano .env

# Or use sed to update (replace with your actual tokens):
sed -i '' 's/xoxb-your-bot-token-here/xoxb-ACTUAL-TOKEN/' .env
sed -i '' 's/xapp-your-app-token-here/xapp-ACTUAL-TOKEN/' .env
sed -i '' 's/C01234567890/C-ACTUAL-CHANNEL-ID/' .env
```

Your `.env` should look like:
```bash
SLACK_BOT_TOKEN=xoxb-1234567890123-1234567890123-abcdefghijklmnopqrstuvwx
SLACK_APP_TOKEN=xapp-1-A01234567890-1234567890123-abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ
SLACK_CHANNEL_ID=C01234567890
BRIDGE_PORT=3030
```

---

## Step 4: Start the Bridge

```bash
# Terminal 1: Start bridge
bun src/bridge.ts

# Expected output:
# 🚀 Starting opencode-slack-bridge...
# 
# ✓ Configuration validated
# ✓ Database initialized
# ✓ Connected to Slack via Socket Mode
# ✓ Bridge started on http://127.0.0.1:3030
# 
# ✅ Bridge is ready!
# Listening for questions from OpenCode...
```

**Leave this terminal running!**

---

## Step 5: Test Manually

Open a new terminal:

```bash
# Run the manual test script
bun run test:manual

# This will:
# 1. Check bridge is running
# 2. Send a test question
# 3. Wait for you to reply in Slack
```

**On your phone/Slack:**
1. Open your Slack workspace
2. Go to the channel you configured
3. You should see a message from the bot: "🤖 OpenCode Agent Question"
4. Reply in the thread with: `YES`

**Back in terminal:**
- The script should unblock and show your reply!

If this works, everything is configured correctly! ✅

---

## Step 6: Install Tool for OpenCode

```bash
# Install the ask-human tool
bun run install-tool

# Restart OpenCode to load the new tool
# (if OpenCode is running)
```

---

## Step 7: Test with OpenCode

In OpenCode, the AI can now call the tool:

```typescript
// The AI can now do this automatically:
const answer = await askHuman({
  question: "Should I proceed with deployment?",
  context: "Migration will take ~5 minutes and requires downtime"
});

console.log(`Human said: ${answer}`);
```

---

## Troubleshooting

### Bridge won't start

**Error: Missing environment variables**
- Check `.env` file has all three Slack tokens
- Ensure no quotes around values
- Verify tokens start with `xoxb-`, `xapp-`, and `C`

**Error: Port already in use**
```bash
# Check what's using port 3030
lsof -i :3030

# Kill it or change BRIDGE_PORT in .env
```

### No message in Slack

**Check:**
1. Bot is installed in workspace (see Slack app settings)
2. Bot is invited to the channel:
   ```
   In Slack: @OpenCode Bridge
   Then click "Invite to Channel"
   ```
3. Channel ID is correct (starts with `C`)

### Manual test times out

**Check:**
1. Bridge is running (Terminal 1 should show "Bridge is ready")
2. You replied in the correct thread (not main channel)
3. You replied within 60 seconds
4. Check bridge terminal for error messages

### Tool not found in OpenCode

**Check:**
1. Tool is installed: `ls ~/.config/opencode/tools/ask-human.ts`
2. OpenCode was restarted after installing tool
3. Bridge is running on port 3030

---

## Daily Usage

```bash
# Start bridge (run once, leave running)
bun src/bridge.ts

# Or with hot reload for development:
bun run dev
```

That's it! The bridge will stay running and handle questions as they come.

---

## Next Steps

- ✅ You now have a working bridge!
- 📚 Read `DEVELOPMENT.md` for development workflow
- 🏗️ See `ARCHITECTURE.md` for system design
- 📋 Check `BACKLOG.md` for future enhancements
- 🤝 See `CONTRIBUTING.md` (when created) to contribute

---

## Quick Reference

| Command | Purpose |
|---------|---------|
| `bun src/bridge.ts` | Start bridge daemon |
| `bun run dev` | Start with hot reload |
| `bun test` | Run unit tests |
| `bun run test:manual` | Manual end-to-end test |
| `bun run install-tool` | Install tool for OpenCode |
| `curl http://localhost:3030/health` | Check if bridge is running |

---

**Need help?** Check `DEVELOPMENT.md` or open an issue on GitHub.
