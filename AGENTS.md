# Agent Guidelines for opencode-slack-bridge

This document provides guidelines for AI coding agents working in this repository.

## Project Overview

**opencode-slack-bridge** is a human-in-the-loop OpenCode plugin that enables autonomous AI sessions to request decisions from humans via Slack. When OpenCode calls the `ask-human` tool, a message is sent to your phone via Slack. Your reply unblocks the AI session.

**Architecture:**
- Local daemon (`bridge.ts`): HTTP server + SQLite queue + Slack Socket Mode
- OpenCode tool (`tool.ts`): Custom tool definition using `@opencode-ai/plugin`
- Slack Socket Mode: Outbound WebSocket (no public URL needed)
- Published to npm as `opencode-slack-bridge`

**Key Files:**
- `src/bridge.ts` - Local daemon handling HTTP, SQLite, and Slack Socket Mode
- `src/tool.ts` - OpenCode custom tool definition for `ask-human`

## Build, Test, and Lint Commands

### Setup
```bash
bun install                    # Install dependencies (uses Bun, not npm)
```

### Development
```bash
bun run dev                    # Start bridge daemon with hot reload
bun src/bridge.ts              # Run bridge daemon directly
bun run build                  # Compile TypeScript and prepare for npm publish
```

### Testing
```bash
bun test                       # Run all tests
bun test --watch               # Run tests in watch mode
bun test src/bridge.test.ts    # Run a single test file
bun test --coverage            # Run tests with coverage report
```

### Linting and Formatting
```bash
bun run lint                   # Run ESLint
bun run lint:fix               # Auto-fix linting issues
bun run format                 # Format code with Prettier
bun run format:check           # Check formatting without making changes
bun run typecheck              # Run TypeScript type checking
```

### Publishing
```bash
bun run build                  # Build before publishing
npm publish                    # Publish to npm (use npm for publishing)
```

## Commands / Aliases

### FCP (Feature Branch, Commit, Push)

When the user says **FCP**, perform the following git workflow:

1. **Feature Branch** - Create a new git branch (or confirm current branch is not main/master)
2. **Commit** - Stage relevant changes and commit with an appropriate conventional commit message
3. **Push** - Push the branch to the remote repository with `-u` flag if first push

**Example workflow:**
```bash
# 1. Create/verify branch (if on main)
git checkout -b feature/add-http-endpoints

# 2. Stage and commit
git add <relevant-files>
git commit -m "feat: add HTTP endpoints for ask and reply"

# 3. Push to remote
git push -u origin feature/add-http-endpoints
```

**Commit message format:**
- Use conventional commits: `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`
- Keep messages clear and descriptive
- Focus on "why" not "what"

**Safety rules:**
- Never push directly to main/master without explicit user request
- Follow all git safety protocols from the system instructions
- Ask user for branch name if creating a new branch (or infer from changes)

### SMP (Switch to Main and Pull)

When the user says **SMP**, perform the following git workflow:

1. **Switch to main** - Checkout the main branch
2. **Pull** - Pull the latest changes from the remote repository

**Example workflow:**
```bash
git checkout main && git pull
```

This is useful for quickly syncing your local main branch with the remote after merging a PR or when starting new work.

## Code Style Guidelines

### File Organization
- **`src/bridge.ts`** - Main daemon: HTTP server, SQLite state, Slack Socket Mode client
- **`src/tool.ts`** - OpenCode custom tool definition (copied to `.opencode/tools/`)
- Tests go alongside source files with `.test.ts` extension
- Keep the codebase minimal - only two main files plus supporting types/utils as needed

### Import Order
Organize imports in the following order, with blank lines between groups:
1. Bun built-ins (e.g., `bun:sqlite`)
2. External dependencies (e.g., `@slack/socket-mode`, `@opencode-ai/plugin`)
3. Type imports (use `import type` for type-only imports)
4. Relative imports

Example:
```typescript
import { Database } from 'bun:sqlite';

import { SocketModeClient } from '@slack/socket-mode';
import { WebClient } from '@slack/web-api';

import type { Question, Reply } from './types';
```

### TypeScript Guidelines

#### Type Definitions
- Use `interface` for object shapes that may be extended
- Use `type` for unions, intersections, and utility types
- Always provide explicit return types for functions
- Avoid `any`; use `unknown` if type is truly unknown
- Use strict TypeScript settings (strict mode enabled)

#### Naming Conventions
- **Files**: Use kebab-case (e.g., `bridge.ts`, `tool.ts`)
- **Classes**: Use PascalCase (e.g., `SlackBridge`)
- **Interfaces**: Use PascalCase without 'I' prefix (e.g., `Question`, `Reply`)
- **Types**: Use PascalCase (e.g., `SessionState`)
- **Functions/Variables**: Use camelCase (e.g., `handleMessage`, `sendQuestion`)
- **Constants**: Use UPPER_SNAKE_CASE (e.g., `DEFAULT_TIMEOUT`, `BRIDGE_PORT`)
- **Private members**: Use `#` prefix for private class fields (Bun/modern TS)

#### Function Style
- Prefer `async/await` over raw promises
- Use arrow functions for inline callbacks
- Use regular functions for class methods
- Keep functions small and focused (< 50 lines)
- Extract complex logic into helper functions

Example:
```typescript
async function handleSlackReply(threadTs: string, text: string): Promise<void> {
  const question = await db.getQuestion(threadTs);
  await resolveQuestion(question.id, text);
}
```

### Error Handling

#### Error Patterns
- Always handle errors explicitly; never leave promises unhandled
- Use try-catch blocks for async operations
- Log errors with appropriate context
- Return error responses rather than throwing in API handlers
- Create custom error classes for domain-specific errors

Example:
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

async function sendQuestion(question: string, threadTs?: string): Promise<string> {
  try {
    const result = await slackClient.chat.postMessage({
      channel: process.env.SLACK_CHANNEL_ID!,
      text: question,
      thread_ts: threadTs,
    });
    return result.ts!;
  } catch (error) {
    console.error('Failed to send Slack message:', error);
    throw new BridgeError('SLACK_SEND_FAILED', 'slack', { question });
  }
}
```

### Logging
- Use `console.log/error/warn` for simplicity (daemon is local, not production service)
- Include relevant context in log messages (question ID, thread TS, session info)
- Log key events: question sent, reply received, timeout, errors
- Never log sensitive data (Slack tokens, user messages beyond what's needed for debugging)
- Keep logs concise - this is a lightweight bridge, not a complex service

### Testing Guidelines
- Write unit tests for core logic (question queueing, reply matching, state management)
- Use descriptive test names: `it('should queue question and return pending state')`
- Follow AAA pattern: Arrange, Act, Assert
- Mock external dependencies (Slack API calls, use in-memory SQLite for tests)
- Focus on critical paths: question/reply flow, timeouts, thread isolation
- Test error cases: Slack API failures, database errors, concurrent requests

Example:
```typescript
import { describe, it, expect, beforeEach } from 'bun:test';

describe('SlackBridge', () => {
  it('should send question to Slack and store in database', async () => {
    // Arrange
    const bridge = new SlackBridge(mockSlackClient, testDb);
    const question = 'Should I proceed with deployment?';
    
    // Act
    const questionId = await bridge.askHuman(question);
    
    // Assert
    expect(mockSlackClient.chat.postMessage).toHaveBeenCalledWith(
      expect.objectContaining({ text: question })
    );
    expect(await testDb.getQuestion(questionId)).toBeDefined();
  });
});
```

### Comments and Documentation
- Use JSDoc comments for public APIs and exported functions
- Keep comments focused on "why" not "what"
- Update comments when code changes
- Document complex algorithms or business logic
- Avoid obvious comments

### Async Patterns
- Always await async functions in tests
- Use `Promise.all()` sparingly - most operations are sequential
- Implement long-polling for `/reply` endpoint with configurable timeout
- Handle race conditions in reply matching (multiple sessions, concurrent questions)
- Use SQLite transactions for atomic state updates

### Security
- Never commit secrets or API tokens to git
- Required env vars: `SLACK_BOT_TOKEN`, `SLACK_APP_TOKEN`, `SLACK_CHANNEL_ID`
- Validate all input from Slack events (check channel, thread_ts, message structure)
- This is a local daemon (localhost only), but still validate HTTP requests
- Socket Mode handles authentication; no need for signing secret verification

## Git Commit Guidelines
- Use conventional commits: `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`
- Keep commits focused and atomic
- Write clear, descriptive commit messages
- Reference issue numbers when applicable

## Additional Notes

### Slack Setup Requirements
- Create Slack app with Socket Mode enabled
- Required scopes: `chat:write`, `channels:read`
- Subscribe to `message` events in Socket Mode
- Set env vars: `SLACK_BOT_TOKEN`, `SLACK_APP_TOKEN`, `SLACK_CHANNEL_ID`

### SQLite Schema
- Keep schema simple: questions table with `id`, `text`, `thread_ts`, `reply`, `status`, `created_at`
- Use `bun:sqlite` built-in (no external dependencies)
- Store state locally (bridge is stateful daemon)

### OpenCode Integration
- Tool definition in `tool.ts` uses `@opencode-ai/plugin` SDK
- Tool POSTs to `http://localhost:3030/ask` (bridge HTTP endpoint)
- Long-polls `GET /reply?questionId=...` until reply received
- No OpenCode config changes needed - just drop `tool.ts` in `.opencode/tools/`

### Publishing Checklist
- MIT license in package.json
- Clear README with setup instructions and architecture diagram
- Test on both macOS and Linux before publishing
- Verify Bun compatibility (primary runtime)
- Run all checks: `bun run lint && bun run typecheck && bun test`
- Target audience: SST/OpenCode community

### Development Workflow
- Start bridge: `bun src/bridge.ts`
- Bridge runs on `http://localhost:3030` by default
- Test manually: `curl -X POST http://localhost:3030/ask -d '{"question":"test"}'`
- Reply from Slack on your phone - bridge captures and returns via `/reply` endpoint
