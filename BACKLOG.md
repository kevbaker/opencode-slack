# opencode-slack-bridge Backlog

---

## Epic 1 — Core Bridge Implementation

*Status: Not Started*

Build the foundational bridge daemon that enables OpenCode to ask questions via Slack and receive replies. This includes the HTTP server, SQLite state management, and Slack Socket Mode integration.

### User Stories

- [ ] Set up TypeScript + Bun project structure with proper configuration
- [ ] Implement SQLite schema and database initialization
- [ ] Create HTTP POST /ask endpoint to receive questions from OpenCode tool
- [ ] Create HTTP GET /reply endpoint with long-polling support
- [ ] Integrate Slack Socket Mode client for receiving messages
- [ ] Implement Slack message sending via Web API (chat.postMessage)
- [ ] Match incoming Slack replies to questions using thread_ts
- [ ] Handle concurrent questions across multiple OpenCode sessions
- [ ] Add error handling and logging throughout bridge
- [ ] Write unit tests for core question/reply matching logic

---

## Epic 2 — OpenCode Tool Definition

*Status: Not Started*

Create the OpenCode custom tool that autonomous AI agents will call to ask humans for decisions. The tool should integrate seamlessly with the bridge daemon and provide a clean API for agents.

### User Stories

- [ ] Implement tool.ts using @opencode-ai/plugin SDK
- [ ] Define ask-human tool schema with proper parameter validation
- [ ] Implement HTTP client to POST questions to bridge
- [ ] Implement long-polling logic to wait for human replies
- [ ] Add timeout handling for unanswered questions
- [ ] Document tool usage in JSDoc comments
- [ ] Test tool integration with local bridge daemon
- [ ] Create example usage scenarios for documentation

---

## Epic 3 — Configuration & Setup

*Status: Not Started*

Make the bridge easy to set up and configure for users. This includes environment variable management, Slack app configuration documentation, and providing clear error messages when misconfigured.

### User Stories

- [ ] Create .env.example with placeholder values
- [ ] Implement environment variable validation on startup
- [ ] Add clear error messages for missing or invalid configuration
- [ ] Document Slack app creation process (Socket Mode, scopes, tokens)
- [ ] Create setup script or guide for first-time users
- [ ] Validate Slack tokens have required scopes before connecting
- [ ] Add configuration validation to fail fast with helpful errors

---

## Epic 4 — Testing & Quality

*Status: Not Started*

Ensure the bridge is reliable through comprehensive testing, including unit tests, integration tests, and manual testing workflows.

### User Stories

- [ ] Set up Bun test framework and test utilities
- [ ] Write unit tests for SQLite operations
- [ ] Create mock Slack client for testing
- [ ] Write integration tests for full question/reply flow
- [ ] Test timeout behavior and edge cases
- [ ] Add test coverage reporting
- [ ] Create manual testing guide with curl commands
- [ ] Test concurrent question handling
- [ ] Test thread isolation across sessions
- [ ] Add linting (ESLint) and formatting (Prettier) configuration

---

## Epic 5 — Documentation & Publishing

*Status: Not Started*

Prepare the project for open source release on npm. This includes comprehensive documentation, examples, and publishing setup.

### User Stories

- [ ] Write comprehensive README with architecture diagram
- [ ] Document HTTP API contract with examples
- [ ] Create usage examples for common scenarios
- [ ] Add MIT license file
- [ ] Set up npm publishing configuration in package.json
- [ ] Create GitHub repository with proper description
- [ ] Write CONTRIBUTING.md for open source contributors
- [ ] Add screenshots or demo video showing bridge in action
- [ ] Test installation flow on fresh machine
- [ ] Publish v1.0.0 to npm registry
- [ ] Submit to awesome-opencode list
- [ ] Share with SST/OpenCode community

---

## Epic 6 — Enhancements (Future)

*Status: Not Started*

Nice-to-have features that can be added after the core functionality is stable. These are lower priority and should only be implemented if there's clear user demand.

### User Stories

- [ ] Add support for multiple Slack channels per bridge instance
- [ ] Implement question history view (web UI or CLI command)
- [ ] Add metrics/stats dashboard (questions asked, response time, etc.)
- [ ] Support question templates or predefined choices
- [ ] Add ability to cancel pending questions
- [ ] Implement retry logic for failed Slack API calls
- [ ] Add support for Slack threads with context from previous messages
- [ ] Create Docker image for easy deployment
- [ ] Add health check endpoint for monitoring
- [ ] Support alternative notification channels (email, Discord, etc.)
