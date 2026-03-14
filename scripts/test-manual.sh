#!/usr/bin/env bash

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

BRIDGE_URL="http://127.0.0.1:3030"

echo -e "${BLUE}🧪 Manual Test Script for opencode-slack-bridge${NC}"
echo ""

# Check if bridge is running
echo -e "${YELLOW}→${NC} Checking if bridge is running..."
if ! curl -s "${BRIDGE_URL}/health" > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠${NC} Bridge is not running!"
    echo "   Start it with: bun src/bridge.ts"
    echo ""
    exit 1
fi

echo -e "${GREEN}✓${NC} Bridge is running"
echo ""

# Send test question
echo -e "${YELLOW}→${NC} Sending test question to bridge..."
RESPONSE=$(curl -s -X POST "${BRIDGE_URL}/ask" \
  -H "Content-Type: application/json" \
  -d '{
    "question": "Test question from manual test script - please reply with YES",
    "context": "This is a test of the opencode-slack-bridge",
    "sessionId": "test-session"
  }')

echo -e "${GREEN}✓${NC} Question sent!"
echo ""

# Parse questionId from response
QUESTION_ID=$(echo "$RESPONSE" | grep -o '"questionId":"[^"]*"' | cut -d'"' -f4)

if [ -z "$QUESTION_ID" ]; then
    echo "❌ Failed to parse questionId from response:"
    echo "$RESPONSE"
    exit 1
fi

echo "Response:"
echo "$RESPONSE" | sed 's/^/  /'
echo ""
echo -e "${YELLOW}📱 Check your Slack app now and reply in the thread!${NC}"
echo ""
echo -e "${YELLOW}→${NC} Waiting for reply (timeout: 60 seconds)..."
echo "   Question ID: $QUESTION_ID"
echo ""

# Long-poll for reply
REPLY_RESPONSE=$(curl -s "${BRIDGE_URL}/reply?questionId=${QUESTION_ID}&timeout=60000")

echo -e "${GREEN}✓${NC} Reply received!"
echo ""
echo "Response:"
echo "$REPLY_RESPONSE" | sed 's/^/  /'
echo ""

# Check if we got an answer
STATUS=$(echo "$REPLY_RESPONSE" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)

if [ "$STATUS" = "answered" ]; then
    REPLY=$(echo "$REPLY_RESPONSE" | grep -o '"reply":"[^"]*"' | cut -d'"' -f4)
    echo -e "${GREEN}✅ Success! Human replied: ${REPLY}${NC}"
    echo ""
elif [ "$STATUS" = "timeout" ]; then
    echo -e "${YELLOW}⏱️  Timeout - no reply received within 60 seconds${NC}"
    echo ""
else
    echo -e "${YELLOW}⚠ Unexpected status: ${STATUS}${NC}"
    echo ""
fi

echo "✅ Manual test complete!"
echo ""
