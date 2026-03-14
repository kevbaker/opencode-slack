# Architecture Guardrails

This document defines the structural rules for the codebase. Read this before modifying the project structure or adding new dependencies.

For build and development conventions, see `AGENTS.md`.

---

## Pattern: Minimal Daemon Architecture

The opencode-slack-bridge uses a minimal, single-process daemon architecture. The codebase is intentionally kept small with only two main files plus supporting utilities.

### File Layout

```
src/
  bridge.ts          # HTTP server + SQLite state + Slack Socket Mode client
  tool.ts            # OpenCode custom tool definition for ask-human
  types.ts           # Shared type definitions (optional)
package.json         # Bun project configuration
tsconfig.json        # TypeScript configuration
```

### Core Components

| Component        | Responsibility                                                                 | Dependencies                           |
|------------------|-------------------------------------------------------------------------------|----------------------------------------|
| bridge.ts        | Local daemon: HTTP endpoints, SQLite queue, Slack Socket Mode listener       | `bun:sqlite`, `@slack/socket-mode`, `@slack/web-api` |
| tool.ts          | OpenCode tool definition: POSTs questions, long-polls for replies            | `@opencode-ai/plugin`                  |

### Naming Conventions

| Term         | Meaning                                                                     |
|--------------|-----------------------------------------------------------------------------|
| Question     | A question sent from OpenCode to human, stored in SQLite with pending state |
| Reply        | Human response from Slack, matched to question via thread_ts                |
| Bridge       | The local daemon that mediates between OpenCode tool and Slack              |
| Thread       | Slack thread used to isolate concurrent questions/sessions                  |

---

## Dependency Rules

These are hard rules to keep the codebase minimal and maintainable:

1. **bridge.ts** → Uses Bun built-ins (`bun:sqlite`) and Slack SDKs only
2. **tool.ts** → Uses `@opencode-ai/plugin` SDK and standard fetch for HTTP
3. **No external frameworks** → No Express, Fastify, etc. Use Bun's built-in HTTP server
4. **No ORM** → Use `bun:sqlite` directly with raw SQL
5. **No logging libraries** → Use `console.log/error/warn` for simplicity
6. **Minimal abstractions** → Prefer inline logic over excessive class hierarchies

The bridge is a local daemon (localhost only), not a production service. Optimize for simplicity and debuggability, not enterprise patterns.

---

## Configuration: Environment Variables Only

This is a local daemon with minimal configuration. All settings via environment variables.

| Variable           | Purpose                                    | Required | Committed? |
|--------------------|--------------------------------------------|----------|------------|
| `SLACK_BOT_TOKEN`  | Slack bot token (xoxb-...)                | Yes      | No         |
| `SLACK_APP_TOKEN`  | Slack app token for Socket Mode (xapp-...) | Yes      | No         |
| `SLACK_CHANNEL_ID` | Channel ID where questions are sent       | Yes      | No         |
| `BRIDGE_PORT`      | HTTP server port (default: 3030)          | No       | No         |

Provide a `.env.example` with placeholder values:

```bash
SLACK_BOT_TOKEN=xoxb-your-bot-token
SLACK_APP_TOKEN=xapp-your-app-token
SLACK_CHANNEL_ID=C01234567890
BRIDGE_PORT=3030
```

Never commit `.env` to git. Add it to `.gitignore`.

---

## State Management: SQLite Schema

The bridge maintains state in a local SQLite database (`bridge.db`).

### Schema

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

CREATE INDEX idx_thread_ts ON questions(thread_ts);
CREATE INDEX idx_status ON questions(status);
```

### State Transitions

1. `pending` → Question sent to Slack, waiting for reply
2. `answered` → Reply received from Slack
3. `timeout` → No reply within timeout window (optional)

Use SQLite transactions for atomic state updates when handling concurrent questions.

---

## HTTP API Contract

The bridge exposes two endpoints for the OpenCode tool:

### POST /ask

Send a question to Slack and queue it.

**Request:**
```json
{
  "question": "Should I proceed with deployment?",
  "sessionId": "optional-session-identifier"
}
```

**Response:**
```json
{
  "questionId": "uuid-v4",
  "status": "pending"
}
```

### GET /reply?questionId={id}

Long-poll for reply to a specific question.

**Query Parameters:**
- `questionId` (required): UUID from POST /ask
- `timeout` (optional): Timeout in milliseconds (default: 60000)

**Response (reply received):**
```json
{
  "questionId": "uuid-v4",
  "status": "answered",
  "reply": "Yes, proceed"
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

## Slack Integration Pattern

### Socket Mode Flow

1. Bridge starts → Connects to Slack via Socket Mode (outbound WebSocket)
2. Bridge subscribes to `message` events
3. Human replies in Slack → Event arrives via WebSocket
4. Bridge matches reply to question via `thread_ts`
5. Bridge updates SQLite and unblocks long-polling `/reply` request

### Thread Isolation

Each question creates a new Slack thread (or reuses existing thread if `sessionId` provided). This isolates concurrent questions across multiple OpenCode sessions.

**Thread matching:**
- Store `thread_ts` in SQLite when question sent
- Match incoming Slack message to question using `thread_ts`
- Validate message is in correct channel and not from bot

---

## Error Handling

### Patterns

1. **HTTP endpoints** → Return error JSON, never throw exceptions
2. **Slack API errors** → Log error, return 500 to tool, preserve question in database
3. **SQLite errors** → Log error, fail gracefully (don't crash daemon)
4. **Long-poll timeout** → Return timeout response, don't treat as error

### Custom Errors

```typescript
class BridgeError extends Error {
  constructor(
    message: string,
    public readonly code: string,
    public readonly context?: Record<string, unknown>
  ) {
    super(message);
    this.name = 'BridgeError';
  }
}
```

Error codes: `SLACK_SEND_FAILED`, `DB_ERROR`, `INVALID_REQUEST`, `QUESTION_NOT_FOUND`

---

## Testing Strategy

| Type             | Files                      | Purpose                                      |
|------------------|----------------------------|----------------------------------------------|
| Unit tests       | `*.test.ts`                | Core logic: question queueing, reply matching |
| Integration tests| `*.integration.test.ts`    | Full flow with mock Slack and SQLite         |
| Manual testing   | `curl` commands            | Quick validation during development          |

### Test Utilities

- Mock Slack Socket Mode client for event simulation
- In-memory SQLite database (`:memory:`) for fast tests
- Factory functions for creating test questions/replies

### Manual Testing

```bash
# Start bridge
bun src/bridge.ts

# Send question
curl -X POST http://localhost:3030/ask \
  -H "Content-Type: application/json" \
  -d '{"question":"Should I deploy?"}'

# Poll for reply (in another terminal)
curl "http://localhost:3030/reply?questionId=<uuid-from-above>"

# Reply from Slack on your phone → observe curl unblocks
```

---

## File Organization Rules

| New thing                | Goes in                                      | Notes                              |
|--------------------------|----------------------------------------------|------------------------------------|
| HTTP endpoint logic      | `bridge.ts`                                  | Keep all HTTP handlers in one file |
| SQLite operations        | `bridge.ts` or extract to `db.ts` if >100 LOC | Prefer inline until proven complex |
| Slack event handling     | `bridge.ts`                                  | Single event handler function      |
| OpenCode tool logic      | `tool.ts`                                    | Standalone file copied to `.opencode/tools/` |
| Shared types             | `types.ts` (optional)                        | Only if types used in both files   |
| Test utilities           | `test-utils.ts`                              | Mocks, factories, test helpers     |

**Do NOT create:**
- `src/handlers/` directory (keep handlers in bridge.ts)
- `src/services/` directory (not needed for this small project)
- `src/utils/` directory (extract only if absolutely necessary)
- Multiple configuration files (use env vars only)

---

## Publishing Constraints

Since this is published to npm:

1. **Build output** → Compile TypeScript to `dist/` directory
2. **Entry point** → `package.json` `main` field points to `dist/bridge.js`
3. **Tool distribution** → Include `tool.ts` in published package (users copy to `.opencode/tools/`)
4. **Dependencies** → Keep minimal; avoid heavy dependencies that bloat package
5. **License** → MIT license in `package.json` and `LICENSE` file
6. **README** → Clear setup instructions, architecture diagram, usage examples

### package.json structure

```json
{
  "name": "opencode-slack-bridge",
  "version": "1.0.0",
  "type": "module",
  "main": "dist/bridge.js",
  "bin": {
    "opencode-slack-bridge": "dist/bridge.js"
  },
  "files": ["dist/", "tool.ts"],
  "scripts": {
    "dev": "bun --watch src/bridge.ts",
    "build": "bun build src/bridge.ts --outdir dist --target bun",
    "test": "bun test"
  }
}
```

---

## Security Considerations

1. **Localhost only** → Bridge should only listen on `127.0.0.1`, not `0.0.0.0`
2. **No authentication** → Bridge is local daemon, no need for auth (user trusts their own machine)
3. **Slack token validation** → Socket Mode handles auth; no need for signing secret
4. **Input validation** → Validate question text length, sanitize for SQLite
5. **Thread validation** → Verify incoming Slack messages match expected channel and thread pattern

---

## Scalability Non-Goals

This is a **local, single-user daemon**. Explicitly NOT designed for:

- Multi-user deployments
- High availability or clustering
- Horizontal scaling
- Production-grade monitoring
- Complex rate limiting

If someone needs those features, they should fork and extend, not complicate the core project.
