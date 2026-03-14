// Shared type definitions for opencode-slack-bridge

export interface Question {
  id: string;
  text: string;
  context?: string;
  threadTs: string;
  reply: string | null;
  status: 'pending' | 'answered' | 'timeout';
  createdAt: number;
  answeredAt: number | null;
  sessionId?: string;
}

export interface AskRequest {
  question: string;
  context?: string;
  sessionId?: string;
}

export interface AskResponse {
  questionId: string;
  status: 'pending';
  threadTs: string;
}

export interface ReplyResponse {
  questionId: string;
  status: 'answered' | 'timeout';
  reply?: string;
  answeredAt?: number;
}

export class BridgeError extends Error {
  constructor(
    message: string,
    public readonly code: string,
    public readonly context?: Record<string, unknown>
  ) {
    super(message);
    this.name = 'BridgeError';
  }
}
