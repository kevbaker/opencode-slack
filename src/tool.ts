import { tool } from '@opencode-ai/plugin';

/**
 * OpenCode custom tool: ask-human
 * 
 * Enables autonomous AI agents to request decisions from humans via Slack.
 * The tool sends a question to Slack and blocks (long-polls) until the human replies.
 * 
 * Usage:
 *   Copy this file to ~/.config/opencode/tools/ask-human.ts
 *   Restart OpenCode to load the tool
 *   Ensure the bridge daemon is running: bun src/bridge.ts
 * 
 * Example:
 *   const answer = await askHuman({
 *     question: "Should I proceed with deployment?",
 *     context: "Migration will take ~5 minutes and requires downtime"
 *   });
 */

export default tool({
  description: 'Ask a human for a decision or input when uncertain. The question is sent to Slack, and the tool waits for a reply.',
  
  args: {
    question: tool.schema.string()
      .max(2000)
      .describe('The question to ask the human (max 2000 characters)'),
    
    context: tool.schema.string()
      .optional()
      .describe('Additional context to help the human decide'),
    
    timeout: tool.schema.number()
      .optional()
      .default(60000)
      .describe('Timeout in milliseconds (default: 60000ms = 1 minute)'),
  },
  
  async execute(args, context) {
    const bridgeUrl = 'http://127.0.0.1:3030';
    
    try {
      // Step 1: Send question to bridge
      const askResponse = await fetch(`${bridgeUrl}/ask`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          question: args.question,
          context: args.context,
          sessionId: context.sessionID,
        }),
      });
      
      if (!askResponse.ok) {
        const error = await askResponse.json();
        throw new Error(`Failed to send question: ${error.error || 'Unknown error'}`);
      }
      
      const { questionId } = await askResponse.json();
      
      // Step 2: Long-poll for reply
      const replyResponse = await fetch(
        `${bridgeUrl}/reply?questionId=${questionId}&timeout=${args.timeout}`,
        {
          method: 'GET',
        }
      );
      
      if (!replyResponse.ok) {
        const error = await replyResponse.json();
        throw new Error(`Failed to get reply: ${error.error || 'Unknown error'}`);
      }
      
      const result = await replyResponse.json();
      
      // Step 3: Handle result
      if (result.status === 'timeout') {
        throw new Error(
          `No reply received within ${args.timeout}ms. The question was sent to Slack but the human did not respond in time.`
        );
      }
      
      if (result.status === 'answered' && result.reply) {
        return result.reply;
      }
      
      throw new Error('Unexpected response from bridge');
      
    } catch (error) {
      // Check if bridge is unavailable
      if (error instanceof TypeError && error.message.includes('fetch')) {
        throw new Error(
          'Cannot connect to opencode-slack-bridge. Make sure the bridge daemon is running: bun src/bridge.ts'
        );
      }
      
      // Re-throw other errors
      throw error;
    }
  },
});
