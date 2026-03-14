import { describe, it, expect, beforeEach, afterEach } from 'bun:test';
import { Database } from 'bun:sqlite';
import type { Question } from './types';

// Helper to create in-memory database for testing
function createTestDatabase(): Database {
  const db = new Database(':memory:');
  
  db.run(`
    CREATE TABLE questions (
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
  
  db.run('CREATE INDEX idx_thread_ts ON questions(thread_ts)');
  db.run('CREATE INDEX idx_status ON questions(status)');
  
  return db;
}

// QuestionStore class for testing (extracted from bridge.ts)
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

describe('QuestionStore', () => {
  let db: Database;
  let store: QuestionStore;
  
  beforeEach(() => {
    db = createTestDatabase();
    store = new QuestionStore(db);
  });
  
  afterEach(() => {
    db.close();
  });
  
  it('should insert and retrieve a question', () => {
    // Arrange
    const question: Question = {
      id: 'test-id-1',
      text: 'Should I proceed?',
      context: 'Migration context',
      threadTs: '1234567890.123456',
      reply: null,
      status: 'pending',
      createdAt: Date.now(),
      answeredAt: null,
      sessionId: 'session-1',
    };
    
    // Act
    store.insertQuestion(question);
    const retrieved = store.getQuestionById('test-id-1');
    
    // Assert
    expect(retrieved).not.toBeNull();
    expect(retrieved?.id).toBe('test-id-1');
    expect(retrieved?.text).toBe('Should I proceed?');
    expect(retrieved?.context).toBe('Migration context');
    expect(retrieved?.status).toBe('pending');
    expect(retrieved?.reply).toBeNull();
  });
  
  it('should retrieve question by thread timestamp', () => {
    // Arrange
    const question: Question = {
      id: 'test-id-2',
      text: 'Test question',
      threadTs: '9876543210.654321',
      reply: null,
      status: 'pending',
      createdAt: Date.now(),
      answeredAt: null,
    };
    
    store.insertQuestion(question);
    
    // Act
    const retrieved = store.getQuestionByThreadTs('9876543210.654321');
    
    // Assert
    expect(retrieved).not.toBeNull();
    expect(retrieved?.id).toBe('test-id-2');
    expect(retrieved?.threadTs).toBe('9876543210.654321');
  });
  
  it('should update reply and status when answer received', () => {
    // Arrange
    const question: Question = {
      id: 'test-id-3',
      text: 'Should I deploy?',
      threadTs: '1111111111.111111',
      reply: null,
      status: 'pending',
      createdAt: Date.now(),
      answeredAt: null,
    };
    
    store.insertQuestion(question);
    
    // Act
    store.updateReply('test-id-3', 'Yes, proceed');
    const updated = store.getQuestionById('test-id-3');
    
    // Assert
    expect(updated?.reply).toBe('Yes, proceed');
    expect(updated?.status).toBe('answered');
    expect(updated?.answeredAt).not.toBeNull();
  });
  
  it('should update status to timeout', () => {
    // Arrange
    const question: Question = {
      id: 'test-id-4',
      text: 'Timeout test',
      threadTs: '2222222222.222222',
      reply: null,
      status: 'pending',
      createdAt: Date.now(),
      answeredAt: null,
    };
    
    store.insertQuestion(question);
    
    // Act
    store.updateStatus('test-id-4', 'timeout');
    const updated = store.getQuestionById('test-id-4');
    
    // Assert
    expect(updated?.status).toBe('timeout');
  });
  
  it('should only return pending questions by thread_ts', () => {
    // Arrange
    const question1: Question = {
      id: 'test-id-5',
      text: 'First question',
      threadTs: '3333333333.333333',
      reply: null,
      status: 'pending',
      createdAt: Date.now(),
      answeredAt: null,
    };
    
    const question2: Question = {
      id: 'test-id-6',
      text: 'Second question',
      threadTs: '3333333333.333333',
      reply: 'Already answered',
      status: 'answered',
      createdAt: Date.now() + 1000,
      answeredAt: Date.now(),
    };
    
    store.insertQuestion(question1);
    store.insertQuestion(question2);
    
    // Act
    const retrieved = store.getQuestionByThreadTs('3333333333.333333');
    
    // Assert
    expect(retrieved?.id).toBe('test-id-5'); // Should get the pending one
    expect(retrieved?.status).toBe('pending');
  });
  
  it('should handle questions without context or sessionId', () => {
    // Arrange
    const question: Question = {
      id: 'test-id-7',
      text: 'Minimal question',
      threadTs: '4444444444.444444',
      reply: null,
      status: 'pending',
      createdAt: Date.now(),
      answeredAt: null,
    };
    
    // Act
    store.insertQuestion(question);
    const retrieved = store.getQuestionById('test-id-7');
    
    // Assert
    expect(retrieved).not.toBeNull();
    expect(retrieved?.context).toBeNull();
    expect(retrieved?.sessionId).toBeNull();
  });
});

describe('Database Schema', () => {
  it('should create all required tables and indexes', () => {
    // Arrange & Act
    const db = createTestDatabase();
    
    // Assert - Check tables exist
    const tables = db.query("SELECT name FROM sqlite_master WHERE type='table'").all();
    const tableNames = tables.map((t: any) => t.name);
    expect(tableNames).toContain('questions');
    
    // Assert - Check indexes exist
    const indexes = db.query("SELECT name FROM sqlite_master WHERE type='index'").all();
    const indexNames = indexes.map((i: any) => i.name);
    expect(indexNames).toContain('idx_thread_ts');
    expect(indexNames).toContain('idx_status');
    
    db.close();
  });
});

describe('Question State Transitions', () => {
  let db: Database;
  let store: QuestionStore;
  
  beforeEach(() => {
    db = createTestDatabase();
    store = new QuestionStore(db);
  });
  
  afterEach(() => {
    db.close();
  });
  
  it('should transition from pending to answered', () => {
    // Arrange
    const question: Question = {
      id: 'state-test-1',
      text: 'State transition test',
      threadTs: '5555555555.555555',
      reply: null,
      status: 'pending',
      createdAt: Date.now(),
      answeredAt: null,
    };
    
    store.insertQuestion(question);
    
    // Act
    store.updateReply('state-test-1', 'Human answer');
    
    // Assert
    const updated = store.getQuestionById('state-test-1');
    expect(updated?.status).toBe('answered');
    expect(updated?.reply).toBe('Human answer');
  });
  
  it('should transition from pending to timeout', () => {
    // Arrange
    const question: Question = {
      id: 'state-test-2',
      text: 'Timeout transition test',
      threadTs: '6666666666.666666',
      reply: null,
      status: 'pending',
      createdAt: Date.now(),
      answeredAt: null,
    };
    
    store.insertQuestion(question);
    
    // Act
    store.updateStatus('state-test-2', 'timeout');
    
    // Assert
    const updated = store.getQuestionById('state-test-2');
    expect(updated?.status).toBe('timeout');
    expect(updated?.reply).toBeNull();
  });
});
