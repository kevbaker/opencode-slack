# 👋 START HERE

**You're almost ready to test opencode-slack-bridge!**

The code is complete and working. You just need to configure Slack tokens.

---

## ⚡ Quick Start (3 Steps)

### Step 1: Get Slack Tokens (5 minutes)

You need 3 tokens from Slack. Choose your guide:

- **Quick version**: [GET_TOKENS.md](GET_TOKENS.md) - TL;DR with just the essentials
- **Detailed version**: [SLACK_SETUP.md](SLACK_SETUP.md) - Step-by-step with troubleshooting

**Where to get them:**
1. Go to https://api.slack.com/apps
2. Create an app (or use existing)
3. Get the 3 tokens (see guides above)

### Step 2: Configure .env

```bash
# Open .env file
nano .env

# Replace the placeholders with your real tokens:
SLACK_BOT_TOKEN=xoxb-your-actual-token
SLACK_APP_TOKEN=xapp-your-actual-token
SLACK_CHANNEL_ID=C-your-channel-id
```

### Step 3: Test It!

```bash
# Verify configuration
bun run check-env

# Start the bridge
bun src/bridge.ts

# In another terminal, test manually
bun run test:manual

# Reply in Slack → watch it work!
```

---

## 📚 Documentation Guide

| Document | When to Read |
|----------|-------------|
| **GET_TOKENS.md** | Right now! Get your Slack tokens (quick) |
| **SLACK_SETUP.md** | If you need detailed Slack setup instructions |
| **QUICKSTART.md** | After tokens configured - full testing guide |
| **DEVELOPMENT.md** | When developing or troubleshooting |
| **README.md** | Complete project documentation |

---

## 🧪 Verify Setup

```bash
# Check if tokens are configured correctly
bun run check-env

# Expected output when correct:
# ✓ SLACK_BOT_TOKEN: Valid (56 chars)
# ✓ SLACK_APP_TOKEN: Valid (92 chars)  
# ✓ SLACK_CHANNEL_ID: Valid (C01234567890)
# ✅ Configuration looks good!
```

---

## 🔍 What Each File Does

### Source Code
- `src/bridge.ts` - Main daemon (HTTP + SQLite + Slack)
- `src/tool.ts` - OpenCode custom tool definition
- `src/types.ts` - TypeScript type definitions
- `src/bridge.test.ts` - Unit tests (9 tests, all passing)

### Scripts
- `scripts/setup.sh` - One-command project setup ✅ Already ran
- `scripts/check-env.sh` - Validate .env configuration
- `scripts/install-tool.sh` - Install tool for OpenCode
- `scripts/test-manual.sh` - Manual end-to-end test

### Documentation
- `START_HERE.md` - This file (orientation)
- `GET_TOKENS.md` - Quick guide to get Slack tokens
- `SLACK_SETUP.md` - Detailed Slack setup guide
- `QUICKSTART.md` - Full testing guide
- `README.md` - Complete documentation
- `DEVELOPMENT.md` - Developer reference
- `ARCHITECTURE.md` - System design
- `AGENTS.md` - AI coding guidelines

---

## 🎯 Current Status

✅ **Complete:**
- Core bridge implementation
- OpenCode tool definition
- All tests passing (9/9)
- Full documentation
- Setup automation

⏳ **Needs Your Action:**
- Configure Slack tokens in .env (5 minutes)
- Test with real Slack workspace

---

## 💡 Common Questions

### "Where do I get the tokens?"

See [GET_TOKENS.md](GET_TOKENS.md) for quick instructions or [SLACK_SETUP.md](SLACK_SETUP.md) for detailed steps.

### "How do I know if my .env is correct?"

Run: `bun run check-env`

### "The bridge won't start"

Check:
1. Run `bun run check-env` to verify tokens
2. Make sure tokens have no quotes or extra spaces
3. Verify bot is installed in Slack workspace
4. See troubleshooting in SLACK_SETUP.md

### "How do I test it?"

```bash
# Terminal 1
bun src/bridge.ts

# Terminal 2
bun run test:manual
```

Then reply in Slack!

### "Can I see what I built?"

Check [BUILD_STATUS.md](BUILD_STATUS.md) for complete project summary.

---

## 🚀 Next Actions

**Right now:**

1. ⏳ Get Slack tokens → [GET_TOKENS.md](GET_TOKENS.md)
2. ⏳ Update .env file
3. ⏳ Run `bun run check-env`
4. ⏳ Test it! → [QUICKSTART.md](QUICKSTART.md)

**After testing:**

- Install tool for OpenCode: `bun run install-tool`
- Read developer guide: [DEVELOPMENT.md](DEVELOPMENT.md)
- See future plans: [BACKLOG.md](BACKLOG.md)

---

## 🎉 You're Ready!

The hard part is done. Just add your Slack tokens and test.

**Start here: [GET_TOKENS.md](GET_TOKENS.md)** 🚀
