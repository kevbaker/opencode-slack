# Feature Spec: ask-human Tool

## Overview

The `ask-human` tool enables autonomous AI agents (running in OpenCode) to request decisions from humans via Slack. When an agent calls this tool, a message is sent to a configured Slack channel, and the tool blocks (long-polls) until the human replies.

## Use Cases

1. **Deployment Decisions**: "Should I deploy to production now or wait for manual review?"
2. **Code Choices**: "Should I use approach A (faster) or approach B (more maintainable)?"
3. **Ambiguity Resolution**: "The user said 'update the API' - do they mean REST API or GraphQL API?"
4. **Risk Assessment**: "I found 3 security vulnerabilities. Should I fix them now or create tickets?"

## Tool Definition

### Name
`ask-human`

### Description
Ask a human for a decision or input when the AI agent is uncertain or needs approval. The question is sent to Slack, and the tool waits for a reply.

### Parameters

```typescript
{
  question: string;      // The question to ask (required, max 2000 chars)
  context?: string;      // Additional context to help human decide (optional)
  timeout?: number;      // Timeout in milliseconds (optional, default: 60000)
  sessionId?: string;    // Session identifier for thread continuity (optional)
}
```

### Return Value

```typescript
{
  answer: string;        // Human's reply from Slack
  timestamp: number;     // Unix timestamp when reply received
}
```

### Error Cases

- `TIMEOUT`: No reply received within timeout window
- `BRIDGE_UNAVAILABLE`: Cannot connect to local bridge daemon
- `SLACK_ERROR`: Failed to send message to Slack

## Implementation Flow

### 1. Tool Invocation (tool.ts)

```typescript
const result = await askHuman({
  question: "Should I proceed with database migration?",
  context: "Migration will take ~5 minutes and requires downtime",
  timeout: 120000 // 2 minutes
});

console.log(`Human replied: ${result.answer}`);
```

### 2. POST to Bridge

Tool POSTs question to `http://localhost:3030/ask`:

```json
{
  "question": "Should I proceed with database migration?",
  "context": "Migration will take ~5 minutes and requires downtime",
  "sessionId": "opencode-session-xyz"
}
```

### 3. Bridge Sends to Slack

Bridge formats message and sends via Slack Web API:

```
🤖 OpenCode needs your decision:

Should I proceed with database migration?

Context: Migration will take ~5 minutes and requires downtime

Reply in this thread to answer.
```

### 4. Long-Poll for Reply

Tool immediately starts long-polling `GET /reply?questionId={id}&timeout=120000`

The request blocks on the server until:
- Human replies in Slack thread → return answer
- Timeout expires → return error

### 5. Human Replies

Human replies in Slack thread: "Yes, proceed"

Bridge receives message via Socket Mode, matches to question via `thread_ts`, updates SQLite, unblocks long-poll request.

### 6. Return to Agent

Tool receives reply and returns to OpenCode agent:

```typescript
{
  answer: "Yes, proceed",
  timestamp: 1710428400000
}
```

Agent continues execution with human input.

## Technical Details

### Thread Management

- Each question creates a new Slack thread (unless `sessionId` provided)
- `sessionId` maps to thread_ts in SQLite for thread reuse
- Multiple agents can ask questions simultaneously (isolated threads)

### State Machine

```
Question States:
  pending → answered
  pending → timeout

Transitions:
  - Created: question inserted with status=pending
  - Replied: Slack message received, status=answered, reply captured
  - Timed out: long-poll timeout expires, status=timeout (optional)
```

### Concurrency

- Bridge handles multiple concurrent questions
- SQLite transactions ensure atomic state updates
- Long-poll requests are multiplexed (no thread-per-request blocking)

### Error Recovery

- If bridge crashes, pending questions remain in SQLite
- On restart, bridge can optionally notify about orphaned questions
- Agents should handle timeout gracefully and retry or bail

## Message Formatting

### Question Message (Slack)

```
🤖 **OpenCode Agent Question**

{question}

{context if provided}

---
Reply in this thread to answer. (Timeout: {timeout}ms)
```

### Reply Validation

- Must be in same thread (thread_ts matches)
- Must be in correct channel
- Must not be from bot user (ignore bot's own messages)
- Any non-empty text is valid reply

## Configuration

Configured via environment variables in bridge:

- `SLACK_BOT_TOKEN`: Bot token with chat:write scope
- `SLACK_APP_TOKEN`: App token for Socket Mode
- `SLACK_CHANNEL_ID`: Where questions are sent
- `BRIDGE_PORT`: HTTP server port (default: 3030)

## Testing

### Unit Tests

- Question queueing in SQLite
- Reply matching logic (thread_ts → question_id)
- Timeout handling
- Concurrent question isolation

### Integration Tests

- Full flow: POST /ask → Slack send → Socket Mode receive → GET /reply
- Mock Slack API responses
- In-memory SQLite for fast tests

### Manual Testing

```bash
# Terminal 1: Start bridge
bun src/bridge.ts

# Terminal 2: Send question
curl -X POST http://localhost:3030/ask \
  -H "Content-Type: application/json" \
  -d '{"question":"Test question?"}'

# Note the questionId in response

# Terminal 3: Poll for reply
curl "http://localhost:3030/reply?questionId=<uuid>"

# Reply from Slack app on phone → observe curl unblocks
```

## Future Enhancements

- Support for multiple choice questions (buttons in Slack)
- Rich formatting (markdown, attachments)
- Question history/audit log
- Web UI for pending questions
- Integration with other chat platforms (Discord, Teams)
