# Development Guide

Quick reference for developing opencode-slack-bridge.

## Setup

```bash
# Run the setup script (installs Bun, dependencies, creates .env)
./scripts/setup.sh

# Configure Slack tokens in .env
nano .env
```

## Development Workflow

### 1. Start the Bridge

```bash
# Option 1: With hot reload (recommended for development)
bun run dev

# Option 2: Direct execution
bun src/bridge.ts
```

### 2. Install the Tool

```bash
# Install tool for OpenCode to use
./scripts/install-tool.sh

# Or manually:
cp src/tool.ts ~/.config/opencode/tools/ask-human.ts
```

### 3. Test Manually

```bash
# Terminal 1: Start bridge
bun src/bridge.ts

# Terminal 2: Send a test question
curl -X POST http://localhost:3030/ask \
  -H "Content-Type: application/json" \
  -d '{"question":"Should I proceed with deployment?"}'

# Note the questionId from response, then:
curl "http://localhost:3030/reply?questionId=<uuid-here>&timeout=30000"

# Reply in Slack on your phone → watch curl unblock with answer
```

## Testing

```bash
# Run all tests
bun test

# Run tests in watch mode
bun test --watch

# Run tests with coverage
bun test --coverage

# Run a single test file
bun test src/bridge.test.ts
```

## Type Checking & Linting

```bash
# Type check
bun run typecheck

# Lint (when configured)
bun run lint
bun run lint:fix
```

## Building

```bash
# Build for production/publishing
bun run build

# Output will be in dist/
```

## Project Structure

```
src/
├── bridge.ts       # Main daemon: HTTP + SQLite + Slack Socket Mode
├── tool.ts         # OpenCode custom tool definition
├── types.ts        # Shared TypeScript types
└── bridge.test.ts  # Unit tests for bridge
```

## Key Files

- `src/bridge.ts` - Core bridge daemon
- `src/tool.ts` - OpenCode tool (copy to `.config/opencode/tools/`)
- `src/types.ts` - Shared types and BridgeError class
- `bridge.db` - SQLite database (auto-created on first run)

## Environment Variables

Required (set in `.env`):
- `SLACK_BOT_TOKEN` - Bot token from Slack app (xoxb-...)
- `SLACK_APP_TOKEN` - App token for Socket Mode (xapp-...)
- `SLACK_CHANNEL_ID` - Channel ID where questions are sent

Optional:
- `BRIDGE_PORT` - HTTP server port (default: 3030)

## Common Tasks

### Add a New Feature

1. Check `BACKLOG.md` for planned features
2. Review `ARCHITECTURE.md` for structural rules
3. Write tests first (TDD approach)
4. Implement feature
5. Run tests: `bun test`
6. Update documentation

### Debug Slack Integration

```bash
# Check Slack Socket Mode connection
# Look for "✓ Connected to Slack via Socket Mode" in logs

# Test Slack API manually
bun --eval "
import { WebClient } from '@slack/web-api';
const client = new WebClient(process.env.SLACK_BOT_TOKEN);
const result = await client.chat.postMessage({
  channel: process.env.SLACK_CHANNEL_ID,
  text: 'Test message'
});
console.log(result);
"
```

### Reset Database

```bash
# Delete database and restart bridge
rm bridge.db
bun src/bridge.ts
```

### Check OpenCode Tool Installation

```bash
# List installed tools
ls ~/.config/opencode/tools/

# View tool content
cat ~/.config/opencode/tools/ask-human.ts
```

## Troubleshooting

### Bridge won't start

- Check `.env` file has all required variables
- Verify Slack tokens are correct
- Check port 3030 isn't already in use: `lsof -i :3030`

### Tool not appearing in OpenCode

- Restart OpenCode after installing tool
- Check tool is in correct location: `~/.config/opencode/tools/ask-human.ts`
- Verify tool syntax: `bun --eval "import t from './src/tool.ts'; console.log(t)"`

### Tests failing

- Ensure Bun is installed: `bun --version`
- Clear node_modules and reinstall: `rm -rf node_modules && bun install`
- Check TypeScript version: `bun run typecheck`

### Slack not responding

- Verify Socket Mode is enabled in Slack app settings
- Check bot token has `chat:write` scope
- Ensure app is installed in workspace
- Verify channel ID is correct (right-click channel → View details)

## Publishing

See `BACKLOG.md` Epic 5 for publishing checklist.

```bash
# Build for publishing
bun run build

# Publish to npm
npm publish
```

## Resources

- [OpenCode Plugin SDK](https://opencode.ai/docs/plugins)
- [Slack Socket Mode](https://api.slack.com/apis/connections/socket)
- [Bun Documentation](https://bun.sh/docs)
- Project documentation: `README.md`, `ARCHITECTURE.md`, `AGENTS.md`
