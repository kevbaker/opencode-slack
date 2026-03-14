# Slack Setup Guide - Get Your Tokens

Complete step-by-step guide to get the 3 tokens you need for `.env`

---

## What You Need

You need 3 values for your `.env` file:

1. **SLACK_BOT_TOKEN** (starts with `xoxb-`)
2. **SLACK_APP_TOKEN** (starts with `xapp-`)
3. **SLACK_CHANNEL_ID** (starts with `C`)

This guide shows you exactly how to get each one.

---

## Step 1: Create Slack App

### 1.1 Go to Slack API

Open your browser and go to:
```
https://api.slack.com/apps
```

### 1.2 Create New App

- Click the green **"Create New App"** button
- Select **"From scratch"**
- Fill in:
  - **App Name**: `OpenCode Bridge` (or any name you like)
  - **Pick a workspace**: Select your Slack workspace from dropdown
- Click **"Create App"**

You'll now see your app's **Basic Information** page.

---

## Step 2: Get App Token (SLACK_APP_TOKEN)

### 2.1 Enable Socket Mode

- In the left sidebar, find and click **"Socket Mode"**
- Toggle **"Enable Socket Mode"** to **ON**
- A popup will appear: **"Generate an app-level token to enable Socket Mode"**

### 2.2 Generate Token

- In the popup:
  - **Token Name**: Enter `Socket Mode Token` (or any name)
  - Click **"Generate"**
- A token will appear starting with `xapp-1-...`

### 2.3 Copy Token

- Click **"Copy"** button or manually select and copy the entire token
- **SAVE THIS TOKEN** - you'll need it for your `.env` file
- Click **"Done"**

**Example token:**
```
xapp-1-A01234567890-1234567890123-abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ
```

✅ **You now have SLACK_APP_TOKEN** (starts with `xapp-`)

---

## Step 3: Add Bot Scopes

### 3.1 Go to OAuth & Permissions

- In the left sidebar, click **"OAuth & Permissions"**
- Scroll down to the **"Scopes"** section
- Find **"Bot Token Scopes"** (NOT "User Token Scopes")

### 3.2 Add Scopes

Click **"Add an OAuth Scope"** button twice to add these two scopes:

1. **`chat:write`**
   - Allows the bot to send messages
   - This is how questions are sent to Slack

2. **`channels:read`**
   - Allows the bot to view channel information
   - This is needed to access channel details

After adding, you should see both scopes listed.

---

## Step 4: Install App to Workspace

### 4.1 Install

- Still on the **"OAuth & Permissions"** page
- Scroll to the very top
- Click the green **"Install to Workspace"** button
- A permissions screen will appear showing what the app can do
- Click **"Allow"**

### 4.2 Get Bot Token

After clicking "Allow", you'll be redirected back to the OAuth & Permissions page.

You'll now see:
- **Bot User OAuth Token**
- A token that starts with `xoxb-`

### 4.3 Copy Token

- Click **"Copy"** button next to the token
- Or manually select and copy the entire token
- **SAVE THIS TOKEN** - you'll need it for your `.env` file

**Example token:**
```
xoxb-1234567890123-1234567890123-abcdefghijklmnopqrstuvwxyz
```

✅ **You now have SLACK_BOT_TOKEN** (starts with `xoxb-`)

---

## Step 5: Subscribe to Events

### 5.1 Go to Event Subscriptions

- In the left sidebar, click **"Event Subscriptions"**
- Toggle **"Enable Events"** to **ON**

### 5.2 Subscribe to Bot Events

- Scroll down to **"Subscribe to bot events"**
- Click **"Add Bot User Event"**
- Add one of these (depending on channel type):

**For public channels:**
- Add: `message.channels`

**For private channels:**
- Add: `message.groups`

**Not sure? Add both:**
- `message.channels`
- `message.groups`

### 5.3 Save Changes

- Scroll to the bottom
- Click **"Save Changes"**

---

## Step 6: Invite Bot to Channel

### 6.1 Open Slack App

- Open Slack (desktop app or web)
- Go to the channel where you want questions to appear
- This can be any channel (create a dedicated #opencode-questions channel if you like)

### 6.2 Invite the Bot

In the channel, type:
```
@OpenCode Bridge
```
(Or whatever you named your app)

Slack will show: **"OpenCode Bridge is not in this channel"**

Click **"Invite Them"** or **"Invite to Channel"**

You should see a message: **"OpenCode Bridge joined #channel-name"**

---

## Step 7: Get Channel ID (SLACK_CHANNEL_ID)

### 7.1 View Channel Details

In the Slack app:
- Right-click the channel name (or click the channel name at the top)
- Select **"View channel details"** from the menu
- OR click the ⓘ icon in the top-right

### 7.2 Find Channel ID

- At the bottom of the details panel, scroll down
- You'll see **"Channel ID"** followed by a code
- The Channel ID starts with `C` (for public channels) or `G` (for private groups)

### 7.3 Copy Channel ID

- Click the Channel ID to copy it
- Or manually select and copy

**Example Channel ID:**
```
C01234567890
```

✅ **You now have SLACK_CHANNEL_ID** (starts with `C` or `G`)

---

## Step 8: Update .env File

Now you have all 3 tokens! Update your `.env` file:

```bash
# Open .env in your editor
nano .env

# Or use your preferred editor:
code .env
vim .env
```

Replace the placeholder values with your actual tokens:

```bash
# Slack Configuration
SLACK_BOT_TOKEN=xoxb-1234567890123-1234567890123-abcdefghijklmnopqrstuvwxyz
SLACK_APP_TOKEN=xapp-1-A01234567890-1234567890123-abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ
SLACK_CHANNEL_ID=C01234567890

# Bridge Configuration (optional)
BRIDGE_PORT=3030
```

**Important:**
- ✅ No quotes around the values
- ✅ No spaces around the `=` sign
- ✅ Each token on its own line

Save and close the file.

---

## Verify Your Setup

### Quick Check

Run this command to verify your .env file is formatted correctly:

```bash
# Check if tokens are present
grep "SLACK_" .env

# Should show something like:
# SLACK_BOT_TOKEN=xoxb-...
# SLACK_APP_TOKEN=xapp-...
# SLACK_CHANNEL_ID=C...
```

### Test Connection

Start the bridge to verify tokens work:

```bash
bun src/bridge.ts
```

**Expected output:**
```
🚀 Starting opencode-slack-bridge...

✓ Configuration validated
✓ Database initialized
✓ Connected to Slack via Socket Mode
✓ Bridge started on http://127.0.0.1:3030

✅ Bridge is ready!
Listening for questions from OpenCode...
```

If you see errors, check the troubleshooting section below.

---

## Troubleshooting

### Error: "Missing required environment variables"

**Problem:** One or more tokens are missing from .env

**Solution:**
```bash
# Check what's in your .env
cat .env

# Make sure you have all three:
# - SLACK_BOT_TOKEN=xoxb-...
# - SLACK_APP_TOKEN=xapp-...
# - SLACK_CHANNEL_ID=C...
```

### Error: "invalid_auth" or "not_authed"

**Problem:** Bot token is incorrect

**Solution:**
1. Go back to https://api.slack.com/apps
2. Click your app
3. Go to "OAuth & Permissions"
4. Copy the **Bot User OAuth Token** again
5. Make sure you copied the FULL token (they're long!)
6. Update SLACK_BOT_TOKEN in .env

### Error: "invalid_app_token"

**Problem:** App token is incorrect

**Solution:**
1. Go back to https://api.slack.com/apps
2. Click your app
3. Go to "Basic Information"
4. Scroll to "App-Level Tokens"
5. Copy the token again (or generate a new one)
6. Update SLACK_APP_TOKEN in .env

### Error: "channel_not_found"

**Problem:** Channel ID is wrong or bot isn't in channel

**Solution:**
1. Verify Channel ID:
   - Right-click channel in Slack
   - View channel details
   - Copy Channel ID from bottom
2. Make sure bot is invited:
   - In the channel, type: `@YourBotName`
   - Click "Invite to Channel"

### Bridge connects but no messages appear

**Problem:** Bot not subscribed to message events

**Solution:**
1. Go to https://api.slack.com/apps
2. Click your app
3. Go to "Event Subscriptions"
4. Enable Events
5. Add bot event: `message.channels`
6. Save Changes
7. Restart your bridge

### Token looks wrong or truncated

**Problem:** Token was copied incorrectly

**Tokens are LONG:**
- Bot token (xoxb-): ~50-60 characters
- App token (xapp-): ~80-100 characters

**Solution:**
- Use the "Copy" button in Slack API dashboard
- Don't copy manually (easy to miss characters)
- Paste directly into .env without editing

---

## Summary Checklist

Before starting the bridge, verify:

- [ ] Slack app created at https://api.slack.com/apps
- [ ] Socket Mode enabled
- [ ] App token generated (xapp-...)
- [ ] Bot scopes added: `chat:write`, `channels:read`
- [ ] App installed to workspace
- [ ] Bot token copied (xoxb-...)
- [ ] Event subscriptions enabled: `message.channels`
- [ ] Bot invited to channel
- [ ] Channel ID copied (C...)
- [ ] All 3 tokens in .env file
- [ ] .env file saved

---

## Next Steps

Once your `.env` is configured:

1. **Start the bridge:**
   ```bash
   bun src/bridge.ts
   ```

2. **Test it:**
   ```bash
   # In another terminal
   bun run test:manual
   ```

3. **Reply in Slack** and watch it work!

---

## Quick Reference

| Token | Where to Get It | Starts With | Length |
|-------|----------------|-------------|---------|
| **Bot Token** | OAuth & Permissions → Bot User OAuth Token | `xoxb-` | ~50-60 chars |
| **App Token** | Socket Mode → Generate token | `xapp-` | ~80-100 chars |
| **Channel ID** | Right-click channel → View details → bottom | `C` or `G` | ~11 chars |

---

## Security Note

⚠️ **Never commit these tokens to git!**

- The `.gitignore` file already excludes `.env`
- Never share tokens in public
- If tokens are exposed, regenerate them at https://api.slack.com/apps

---

**Need more help?** See the troubleshooting section or check Slack's official docs:
https://api.slack.com/authentication/token-types
