#!/usr/bin/env bun

import { Database } from 'bun:sqlite';
import { existsSync } from 'fs';
import { join } from 'path';
import { homedir } from 'os';

import { SocketModeClient } from '@slack/socket-mode';
import { WebClient } from '@slack/web-api';

import type { Question, AskRequest, AskResponse, ReplyResponse } from './types';
import { BridgeError } from './types';

// Configuration paths
const CONFIG_DIR = join(homedir(), '.ask-human');
const CONFIG_FILE = join(CONFIG_DIR, 'config');
const DB_FILE = join(CONFIG_DIR, 'bridge.db');

// Load configuration from file or environment variables
interface Config {
  SLACK_BOT_TOKEN: string;
  SLACK_APP_TOKEN: string;
  SLACK_CHANNEL_ID: string;
  BRIDGE_PORT: number;
}

async function loadConfig(): Promise<Config> {
  const config: Partial<Config> = {
    BRIDGE_PORT: 3030,
  };
  
  // Try to read from config file first
  if (existsSync(CONFIG_FILE)) {
    const configContent = await Bun.file(CONFIG_FILE).text();
    const lines = configContent.split('\n');
    
    for (const line of lines) {
      const trimmed = line.trim();
      if (!trimmed || trimmed.startsWith('#')) continue;
      
      const [key, ...valueParts] = trimmed.split('=');
      const value = valueParts.join('=').trim();
      
      if (key && value) {
        if (key === 'BRIDGE_PORT') {
          config.BRIDGE_PORT = parseInt(value, 10);
        } else {
          (config as any)[key] = value;
        }
      }
    }
  }
  
  // Environment variables override config file
  config.SLACK_BOT_TOKEN = process.env.SLACK_BOT_TOKEN || config.SLACK_BOT_TOKEN;
  config.SLACK_APP_TOKEN = process.env.SLACK_APP_TOKEN || config.SLACK_APP_TOKEN;
  config.SLACK_CHANNEL_ID = process.env.SLACK_CHANNEL_ID || config.SLACK_CHANNEL_ID;
  if (process.env.BRIDGE_PORT) {
    config.BRIDGE_PORT = parseInt(process.env.BRIDGE_PORT, 10);
  }
  
  return config as Config;
}

// Validate required configuration
function validateConfig(config: Partial<Config>): asserts config is Config {
  const missing: string[] = [];
  
  if (!config.SLACK_BOT_TOKEN) missing.push('SLACK_BOT_TOKEN');
  if (!config.SLACK_APP_TOKEN) missing.push('SLACK_APP_TOKEN');
  if (!config.SLACK_CHANNEL_ID) missing.push('SLACK_CHANNEL_ID');
  
  if (missing.length > 0) {
    console.error('❌ Missing required configuration:');
    missing.forEach(key => console.error(`   - ${key}`));
    console.error(`\nPlease set these in ${CONFIG_FILE} or as environment variables.`);
    console.error('See https://github.com/kevbaker/opencode-slack-bridge for setup instructions.\n');
    process.exit(1);
  }
}

// Initialize SQLite database
function initializeDatabase(): Database {
  const db = new Database(DB_FILE);
  
  // Create questions table
  db.run(`
    CREATE TABLE IF NOT EXISTS questions (
      id TEXT PRIMARY KEY,
      text TEXT NOT NULL,
      context TEXT,
      thread_ts TEXT NOT NULL,
      reply TEXT,
      status TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      answered_at INTEGER,
      session_id TEXT
    )
  `);
  
  // Create indexes for performance
  db.run('CREATE INDEX IF NOT EXISTS idx_thread_ts ON questions(thread_ts)');
  db.run('CREATE INDEX IF NOT EXISTS idx_status ON questions(status)');
  
  console.log('✓ Database initialized');
  
  return db;
}

// Database helper functions
class QuestionStore {
  constructor(private db: Database) {}
  
  insertQuestion(question: Question): void {
    const stmt = this.db.prepare(`
      INSERT INTO questions (id, text, context, thread_ts, reply, status, created_at, answered_at, session_id)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `);
    
    stmt.run(
      question.id,
      question.text,
      question.context || null,
      question.threadTs,
      question.reply,
      question.status,
      question.createdAt,
      question.answeredAt,
      question.sessionId || null
    );
  }
  
  getQuestionById(id: string): Question | null {
    const stmt = this.db.prepare(`
      SELECT id, text, context, thread_ts as threadTs, reply, status, 
             created_at as createdAt, answered_at as answeredAt, session_id as sessionId
      FROM questions WHERE id = ?
    `);
    
    return stmt.get(id) as Question | null;
  }
  
  getQuestionByThreadTs(threadTs: string): Question | null {
    const stmt = this.db.prepare(`
      SELECT id, text, context, thread_ts as threadTs, reply, status,
             created_at as createdAt, answered_at as answeredAt, session_id as sessionId
      FROM questions WHERE thread_ts = ? AND status = 'pending'
      ORDER BY created_at DESC LIMIT 1
    `);
    
    return stmt.get(threadTs) as Question | null;
  }
  
  updateReply(id: string, reply: string): void {
    const stmt = this.db.prepare(`
      UPDATE questions
      SET reply = ?, status = 'answered', answered_at = ?
      WHERE id = ?
    `);
    
    stmt.run(reply, Date.now(), id);
  }
  
  updateStatus(id: string, status: Question['status']): void {
    const stmt = this.db.prepare(`
      UPDATE questions SET status = ? WHERE id = ?
    `);
    
    stmt.run(status, id);
  }
}

// Slack client wrapper
class SlackBridge {
  private webClient: WebClient;
  private socketClient: SocketModeClient;
  private store: QuestionStore;
  
  constructor(
    private db: Database,
    private channelId: string,
    private config: Config
  ) {
    this.webClient = new WebClient(config.SLACK_BOT_TOKEN);
    this.socketClient = new SocketModeClient({
      appToken: config.SLACK_APP_TOKEN!,
    });
    this.store = new QuestionStore(db);
    
    this.setupSocketMode();
  }
  
  private setupSocketMode(): void {
    this.socketClient.on('message', async ({ event, body, ack }) => {
      await ack();
      
      try {
        // Only process message events in threads
        if (event.type === 'message' && event.thread_ts && !event.bot_id) {
          await this.handleSlackReply(event.thread_ts, event.text || '');
        }
      } catch (error) {
        console.error('Error handling Slack message:', error);
      }
    });
    
    this.socketClient.on('connected', () => {
      console.log('✓ Connected to Slack via Socket Mode');
    });
    
    this.socketClient.on('disconnected', () => {
      console.warn('⚠ Disconnected from Slack');
    });
    
    this.socketClient.on('error', (error) => {
      console.error('Slack Socket Mode error:', error);
    });
  }
  
  async start(): Promise<void> {
    await this.socketClient.start();
  }
  
  async sendQuestion(text: string, context?: string, sessionId?: string): Promise<{ questionId: string; threadTs: string }> {
    const questionId = crypto.randomUUID();
    
    // Format message for Slack
    let message = `🤖 *OpenCode Agent Question*\n\n${text}`;
    if (context) {
      message += `\n\n_Context:_ ${context}`;
    }
    message += '\n\n---\n_Reply in this thread to answer._';
    
    try {
      const result = await this.webClient.chat.postMessage({
        channel: this.channelId,
        text: message,
        mrkdwn: true,
      });
      
      if (!result.ts) {
        throw new BridgeError('No timestamp returned from Slack', 'SLACK_SEND_FAILED');
      }
      
      const threadTs = result.ts;
      
      // Store question in database
      const question: Question = {
        id: questionId,
        text,
        context,
        threadTs,
        reply: null,
        status: 'pending',
        createdAt: Date.now(),
        answeredAt: null,
        sessionId,
      };
      
      this.store.insertQuestion(question);
      
      console.log(`✓ Question sent to Slack (${questionId})`);
      
      return { questionId, threadTs };
    } catch (error) {
      console.error('Failed to send Slack message:', error);
      throw new BridgeError('Failed to send question to Slack', 'SLACK_SEND_FAILED', { text, error });
    }
  }
  
  private async handleSlackReply(threadTs: string, reply: string): Promise<void> {
    const question = this.store.getQuestionByThreadTs(threadTs);
    
    if (!question) {
      // Not a question we're tracking, ignore
      return;
    }
    
    console.log(`✓ Reply received for question ${question.id}`);
    
    this.store.updateReply(question.id, reply);
  }
  
  waitForReply(questionId: string, timeoutMs: number): Promise<ReplyResponse> {
    return new Promise((resolve) => {
      const startTime = Date.now();
      const pollInterval = 500; // Check every 500ms
      
      const poll = () => {
        const question = this.store.getQuestionById(questionId);
        
        if (!question) {
          resolve({
            questionId,
            status: 'timeout',
          });
          return;
        }
        
        if (question.status === 'answered' && question.reply) {
          resolve({
            questionId,
            status: 'answered',
            reply: question.reply,
            answeredAt: question.answeredAt || undefined,
          });
          return;
        }
        
        const elapsed = Date.now() - startTime;
        if (elapsed >= timeoutMs) {
          this.store.updateStatus(questionId, 'timeout');
          resolve({
            questionId,
            status: 'timeout',
          });
          return;
        }
        
        setTimeout(poll, pollInterval);
      };
      
      poll();
    });
  }
}

// HTTP Server
async function startHTTPServer(bridge: SlackBridge, config: Config): Promise<void> {
  const server = Bun.serve({
    port: config.BRIDGE_PORT,
    hostname: '127.0.0.1', // Localhost only for security
    idleTimeout: 120, // 120 seconds to support long-polling with 60s+ timeouts
    
    async fetch(req) {
      const url = new URL(req.url);
      
      // POST /ask - Send a question to Slack
      if (url.pathname === '/ask' && req.method === 'POST') {
        try {
          const body = await req.json() as AskRequest;
          
          if (!body.question) {
            return Response.json(
              { error: 'Missing required field: question' },
              { status: 400 }
            );
          }
          
          const { questionId, threadTs } = await bridge.sendQuestion(
            body.question,
            body.context,
            body.sessionId
          );
          
          const response: AskResponse = {
            questionId,
            status: 'pending',
            threadTs,
          };
          
          return Response.json(response);
        } catch (error) {
          console.error('Error handling /ask:', error);
          return Response.json(
            { error: 'Failed to send question', details: error instanceof Error ? error.message : 'Unknown error' },
            { status: 500 }
          );
        }
      }
      
      // GET /reply - Long-poll for reply
      if (url.pathname === '/reply' && req.method === 'GET') {
        const questionId = url.searchParams.get('questionId');
        const timeoutParam = url.searchParams.get('timeout');
        const timeout = timeoutParam ? parseInt(timeoutParam, 10) : 60000;
        
        if (!questionId) {
          return Response.json(
            { error: 'Missing required parameter: questionId' },
            { status: 400 }
          );
        }
        
        try {
          const result = await bridge.waitForReply(questionId, timeout);
          return Response.json(result);
        } catch (error) {
          console.error('Error handling /reply:', error);
          return Response.json(
            { error: 'Failed to get reply', details: error instanceof Error ? error.message : 'Unknown error' },
            { status: 500 }
          );
        }
      }
      
      // Health check
      if (url.pathname === '/health' && req.method === 'GET') {
        return Response.json({ status: 'ok', timestamp: Date.now() });
      }
      
      // 404 for unknown routes
      return Response.json(
        { error: 'Not found' },
        { status: 404 }
      );
    },
  });
  
  console.log(`✓ Bridge started on http://${server.hostname}:${server.port}`);
}

// Main entry point
async function main(): Promise<void> {
  console.log('🚀 Starting opencode-slack-bridge...\n');
  
  // Load and validate configuration
  const config = await loadConfig();
  validateConfig(config);
  console.log('✓ Configuration validated');
  console.log(`✓ Config loaded from: ${existsSync(CONFIG_FILE) ? CONFIG_FILE : 'environment variables'}`);
  
  // Ensure config directory exists
  if (!existsSync(CONFIG_DIR)) {
    const fs = await import('fs/promises');
    await fs.mkdir(CONFIG_DIR, { recursive: true });
    console.log(`✓ Created config directory: ${CONFIG_DIR}`);
  }
  
  // Initialize database
  const db = initializeDatabase();
  
  // Initialize Slack bridge
  const bridge = new SlackBridge(db, config.SLACK_CHANNEL_ID, config);
  await bridge.start();
  
  // Start HTTP server
  await startHTTPServer(bridge, config);
  
  console.log('\n✅ Bridge is ready!');
  console.log('Listening for questions from OpenCode...\n');
}

// Run the bridge
main().catch((error) => {
  console.error('Fatal error:', error);
  process.exit(1);
});
