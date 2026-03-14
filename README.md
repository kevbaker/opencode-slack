# opencode-slack-bridge

> **Human-in-the-loop for autonomous AI coding agents**

A lightweight OpenCode plugin that enables autonomous AI sessions to request decisions from humans via Slack. When OpenCode calls the `ask-human` tool, a message is sent to your phone. Your reply unblocks the AI session.

---

## Why This Exists

Autonomous AI coding agents are powerful, but sometimes they need human judgment:

- **Deployment decisions**: "Should I deploy to production now or wait for manual review?"
- **Code choices**: "Should I use approach A (faster) or approach B (more maintainable)?"
- **Ambiguity resolution**: "The user said 'update the API' - do they mean REST API or GraphQL API?"
- **Risk assessment**: "I found 3 security vulnerabilities. Should I fix them now or create tickets?"

This bridge makes it trivial for agents to ask, wait for your answer, and continue.

---

## How It Works

```
┌─────────────┐         ┌──────────────┐         ┌─────────────┐
│             │         │              │         │             │
│  OpenCode   │────────▶│    Bridge    │────────▶│   Slack     │
│   Agent     │  POST   │   (local)    │  Socket │   (phone)   │
│             │  /ask   │              │  Mode   │             │
│             │         │              │         │             │
│             │◀────────│              │◀────────│             │
│             │  reply  │   SQLite     │  reply  │             │
└─────────────┘         └──────────────┘         └─────────────┘
     │                         │                        │
     │  Long-polls /reply      │  Matches via thread_ts │
     │  until answered         │  Updates SQLite        │
     └─────────────────────────┘                        │
                                                        │
                                    "Yes, proceed" ────┘
```

1. Run `bun src/bridge.ts` as a local daemon alongside OpenCode
2. Bridge connects to Slack via Socket Mode (outbound WebSocket, no public URL needed)
3. OpenCode agent calls `ask-human("should I do X or Y?")`
4. `tool.ts` POSTs question to bridge → bridge sends Slack message → long-polls `GET /reply`
5. You reply from your phone → bridge captures reply → returns to OpenCode
6. Agent continues with your input

**Slack threads** isolate concurrent questions from multiple sessions.

---

## Quick Start

### One-Line Install (Recommended)

Install as a daemon with a single command:

```bash
curl -fsSL https://raw.githubusercontent.com/kevbaker/opencode-slack-bridge/main/install.sh | bash
```

This will:
- ✅ Build and install the `ask-human` binary to `/usr/local/bin`
- ✅ Create config file at `~/.ask-human/config`
- ✅ Set up daemon/service (launchd for macOS, systemd for Linux)
- ✅ Install OpenCode tool to `~/.opencode/tools/` (if present)

After installation:
1. Edit `~/.ask-human/config` with your Slack tokens
2. Start the daemon (see post-install instructions)

---

### Manual Installation

If you prefer to install manually or want to contribute:

#### Prerequisites

- [Bun](https://bun.sh) installed (`curl -fsSL https://bun.sh/install | bash`)
- A Slack workspace where you're an admin
- OpenCode installed

#### 1. Create Slack App

1. Go to https://api.slack.com/apps and click **Create New App** → **From scratch**
2. Name it "OpenCode Bridge" and select your workspace
3. Enable **Socket Mode**:
   - Go to **Socket Mode** in sidebar → Toggle on
   - Generate an app-level token with `connections:write` scope
   - Save the token (starts with `xapp-`)
4. Add **Bot Token Scopes**:
   - Go to **OAuth & Permissions** → **Scopes** → **Bot Token Scopes**
   - Add: `chat:write`, `channels:read`
5. Install app to workspace:
   - Go to **Install App** → **Install to Workspace** → Authorize
   - Save the bot token (starts with `xoxb-`)
6. Subscribe to events:
   - Go to **Event Subscriptions** → **Subscribe to bot events**
   - Add: `message.channels` (or `message.groups` for private channels)
   - Save changes
7. Get your channel ID:
   - In Slack, right-click the channel → **View channel details**
   - Scroll down and copy the Channel ID (e.g., `C01234567890`)

#### 2. Install & Configure

```bash
# Clone and install
git clone https://github.com/kevbaker/opencode-slack-bridge.git
cd opencode-slack-bridge
bun install

# Create config file
mkdir -p ~/.ask-human
cp config.example ~/.ask-human/config
nano ~/.ask-human/config
# Edit with your tokens:
#   SLACK_BOT_TOKEN=xoxb-...
#   SLACK_APP_TOKEN=xapp-...
#   SLACK_CHANNEL_ID=C01234567890
```

#### 3. Start Bridge

**Option A: Run directly with Bun** (for development)
```bash
# Create config file first
mkdir -p ~/.ask-human
cp config.example ~/.ask-human/config
nano ~/.ask-human/config  # Edit with your Slack tokens

# Run bridge
bun src/bridge.ts
```

**Option B: Build and install as a binary**
```bash
# Build standalone binary (requires Bun)
bun run build:binary

# Move to your PATH for easy access
sudo mv ask-human /usr/local/bin/

# Create config file
mkdir -p ~/.ask-human
cp config.example ~/.ask-human/config
nano ~/.ask-human/config  # Edit with your Slack tokens

# Now run from anywhere
ask-human
```

**Option C: Run as a daemon** (Keeps running in background)

For **macOS** (launchd):
```bash
# Config is read from ~/.ask-human/config
# (created during installation or manually as shown above)

# Load the daemon
cp daemon/com.opencode.slack-bridge.plist ~/Library/LaunchAgents/
launchctl load ~/Library/LaunchAgents/com.opencode.slack-bridge.plist

# Check status
launchctl list | grep slack-bridge

# View logs
tail -f /usr/local/var/log/opencode-slack-bridge.log
```

For **Linux** (systemd):
```bash
# Config is read from ~/.ask-human/config
# (created during installation or manually as shown above)

# Install and start service
sudo cp daemon/opencode-slack-bridge.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable opencode-slack-bridge
sudo systemctl start opencode-slack-bridge

# Check status
sudo systemctl status opencode-slack-bridge

# View logs
sudo journalctl -u opencode-slack-bridge -f
```

The binary includes the full Bun runtime and all dependencies (~59MB), so you don't need to keep the source code around.

You should see:
```
✓ Bridge started on http://127.0.0.1:3030
✓ Connected to Slack via Socket Mode
✓ Listening for questions from OpenCode...
```

### 4. Install OpenCode Tool

Copy the tool definition to OpenCode's tools directory:

```bash
cp tool.ts ~/.opencode/tools/ask-human.ts
```

OpenCode will auto-load the tool on next startup.

### 5. Test It

**Manual test** (in a new terminal):

```bash
# Send a question
curl -X POST http://localhost:3030/ask \
  -H "Content-Type: application/json" \
  -d '{"question":"Should I proceed with deployment?"}'

# Note the questionId in the response, then poll for reply:
curl "http://localhost:3030/reply?questionId=<uuid-here>"
```

Now check Slack on your phone — reply in the thread, and watch the curl command unblock with your answer!

**In OpenCode**: Just use the agent naturally. When it needs your input, it'll automatically call `ask-human` and wait for your reply.

---

## Project Structure

```
opencode-slack-bridge/
├── src/
│   ├── bridge.ts          # Core daemon: HTTP + SQLite + Slack Socket Mode
│   └── tool.ts            # OpenCode custom tool definition (copy to .opencode/tools/)
│
├── AGENTS.md              # Guidelines for AI coding agents
├── ARCHITECTURE.md        # Architectural rules and patterns
├── BACKLOG.md             # Development roadmap and user stories
├── CLAUDE.md              # Points to AGENTS.md (tool-agnostic)
│
├── .agents/
│   └── specs/
│       └── ask-human-tool.md  # Detailed feature specification
│
├── config/
│   └── bridge.yaml        # Infrastructure configuration (optional)
│
├── .env.example           # Environment variable template
├── .gitignore            # Excludes secrets and build artifacts
├── package.json          # Bun project configuration
└── README.md             # This file
```

### Key Files

| File | Purpose |
|------|---------|
| `src/bridge.ts` | Local HTTP server + SQLite queue + Slack Socket Mode client. The core daemon. |
| `src/tool.ts` | OpenCode custom tool definition using `@opencode-ai/plugin`. Users copy this to `.opencode/tools/`. |
| `AGENTS.md` | Comprehensive guide for AI agents: build commands, code style, testing, conventions. |
| `ARCHITECTURE.md` | Structural rules: minimal daemon pattern, dependency rules, SQLite schema, HTTP API contract. |
| `BACKLOG.md` | Development roadmap with 6 epics and 56+ user stories. |

---

## Configuration

The bridge uses environment variables for configuration (see `.env.example`):

| Variable | Required | Description |
|----------|----------|-------------|
| `SLACK_BOT_TOKEN` | Yes | Bot token from Slack app (starts with `xoxb-`) |
| `SLACK_APP_TOKEN` | Yes | App token for Socket Mode (starts with `xapp-`) |
| `SLACK_CHANNEL_ID` | Yes | Channel ID where questions are sent (e.g., `C01234567890`) |
| `BRIDGE_PORT` | No | HTTP server port (default: `3030`) |

**Security**: The bridge only listens on `127.0.0.1` (localhost). It's not designed for remote access.

---

## API Reference

The bridge exposes two HTTP endpoints for the OpenCode tool:

### `POST /ask`

Send a question to Slack and queue it.

**Request:**
```json
{
  "question": "Should I proceed with deployment?",
  "context": "Migration will take ~5 minutes and requires downtime",
  "sessionId": "optional-session-identifier"
}
```

**Response:**
```json
{
  "questionId": "uuid-v4",
  "status": "pending",
  "threadTs": "1710428400.123456"
}
```

### `GET /reply?questionId={id}&timeout={ms}`

Long-poll for a reply to a specific question.

**Query Parameters:**
- `questionId` (required): UUID from `POST /ask`
- `timeout` (optional): Timeout in milliseconds (default: 60000)

**Response (reply received):**
```json
{
  "questionId": "uuid-v4",
  "status": "answered",
  "reply": "Yes, proceed",
  "answeredAt": 1710428460000
}
```

**Response (timeout):**
```json
{
  "questionId": "uuid-v4",
  "status": "timeout"
}
```

---

## Development

### Commands

```bash
# Install dependencies
bun install

# Run bridge (development mode with hot reload)
bun run dev

# Run bridge (direct)
bun src/bridge.ts

# Run tests
bun test

# Run a single test file
bun test src/bridge.test.ts

# Run tests with coverage
bun test --coverage

# Lint and format
bun run lint
bun run format

# Type checking
bun run typecheck

# Build for publishing
bun run build
```

### Testing

**Unit tests** cover core logic:
```bash
bun test
```

**Manual testing** with curl:
```bash
# Terminal 1: Start bridge
bun src/bridge.ts

# Terminal 2: Send question
curl -X POST http://localhost:3030/ask \
  -H "Content-Type: application/json" \
  -d '{"question":"Test question?"}'

# Terminal 3: Poll for reply
curl "http://localhost:3030/reply?questionId=<uuid-from-above>"

# Reply from Slack → observe curl unblocks
```

### Adding Features

1. **Read the docs**: Start with `ARCHITECTURE.md` for structural rules
2. **Check the backlog**: See `BACKLOG.md` for planned features
3. **Review specs**: Check `.agents/specs/` for detailed feature specs
4. **Follow conventions**: See `AGENTS.md` for code style and patterns

---

## Architecture Highlights

### Minimal Design

- **Two main files**: `bridge.ts` (daemon) + `tool.ts` (OpenCode integration)
- **No frameworks**: Uses Bun's built-in HTTP server and SQLite
- **Simple logging**: `console.log/error/warn` (it's a local daemon, not a production service)
- **Explicit over clever**: Inline logic preferred over excessive abstractions

### State Management

**SQLite schema** (`bridge.db`):
```sql
CREATE TABLE questions (
  id TEXT PRIMARY KEY,           -- UUIDv4 question identifier
  text TEXT NOT NULL,            -- Question text sent to Slack
  thread_ts TEXT NOT NULL,       -- Slack thread timestamp
  reply TEXT,                    -- Human reply (NULL until answered)
  status TEXT NOT NULL,          -- 'pending' | 'answered' | 'timeout'
  created_at INTEGER NOT NULL,   -- Unix timestamp
  answered_at INTEGER            -- Unix timestamp when reply received
);
```

**State transitions**:
- `pending` → Question sent to Slack, waiting for reply
- `answered` → Reply received from Slack
- `timeout` → No reply within timeout window

### Concurrency

- Multiple OpenCode sessions can ask questions simultaneously
- Each question gets isolated Slack thread (via `thread_ts`)
- SQLite transactions ensure atomic state updates
- Long-poll requests multiplexed (no thread-per-request blocking)

---

## Design Principles

1. **Local-first**: Bridge is a local daemon on `127.0.0.1`. No cloud deployment needed.
2. **Stateful by design**: Uses SQLite to persist questions across restarts.
3. **No polling from Slack**: Socket Mode provides push-based events (outbound WebSocket).
4. **Thread isolation**: Concurrent questions don't interfere (separate Slack threads).
5. **Fail gracefully**: Timeouts and errors don't crash the daemon.
6. **Minimal dependencies**: Uses Bun built-ins where possible.

---

## Roadmap

See `BACKLOG.md` for the full development roadmap. High-level phases:

- ✅ **Phase 1**: Project setup and documentation
- 🚧 **Phase 2**: Core bridge implementation (HTTP + SQLite + Slack)
- 🚧 **Phase 3**: OpenCode tool definition and integration
- 🚧 **Phase 4**: Testing and quality assurance
- 🚧 **Phase 5**: Documentation and npm publishing
- 📋 **Phase 6**: Future enhancements (multi-channel, UI, metrics)

---

## Contributing

Contributions welcome! Please:

1. Read `AGENTS.md` for coding conventions
2. Review `ARCHITECTURE.md` for structural rules
3. Check `BACKLOG.md` for planned features
4. Open an issue before starting major work
5. Write tests for new features
6. Follow the existing code style

---

## License

MIT License - see LICENSE file for details

---

## Acknowledgments

Built for the [SST](https://sst.dev) and [OpenCode](https://opencode.ai) communities.

Inspired by the need for human judgment in autonomous AI workflows.

---

## Questions or Issues?

- **Issues**: [GitHub Issues](https://github.com/kevbaker/opencode-slack-bridge/issues)
- **Documentation**: See `AGENTS.md`, `ARCHITECTURE.md`, and `.agents/specs/`
- **Slack setup help**: [Slack API Documentation](https://api.slack.com/docs)

---

**Built with ❤️ using Bun and TypeScript**
