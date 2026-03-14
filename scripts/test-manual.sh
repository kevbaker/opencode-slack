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
echo -e "${YELLOW}→${NC} Waiting for reply (timeout: 90 seconds)..."
echo "   Question ID: $QUESTION_ID"
echo ""

# Long-poll for reply with extended timeout
# Using --max-time to ensure curl doesn't timeout before the server
REPLY_RESPONSE=$(curl -s --max-time 95 "${BRIDGE_URL}/reply?questionId=${QUESTION_ID}&timeout=90000")
CURL_EXIT=$?

if [ $CURL_EXIT -ne 0 ]; then
    echo -e "${RED}✗${NC} curl command failed with exit code: $CURL_EXIT"
    if [ $CURL_EXIT -eq 28 ] || [ $CURL_EXIT -eq 52 ]; then
        echo "   (Connection timeout - you might have taken longer than 90 seconds to reply)"
    fi
    echo ""
    echo "Checking database directly..."
    if command -v sqlite3 &> /dev/null; then
        DB_RESULT=$(sqlite3 bridge.db "SELECT reply, status FROM questions WHERE id = '${QUESTION_ID}';" 2>/dev/null || echo "")
        if [ -n "$DB_RESULT" ]; then
            REPLY=$(echo "$DB_RESULT" | cut -d'|' -f1)
            STATUS=$(echo "$DB_RESULT" | cut -d'|' -f2)
            echo "Database shows: status=$STATUS, reply=$REPLY"
            if [ "$STATUS" = "answered" ] && [ -n "$REPLY" ]; then
                echo -e "${GREEN}✅ Reply was captured! Human replied: ${REPLY}${NC}"
                echo ""
                echo "✅ The bridge is working, just took longer than curl timeout."
                exit 0
            fi
        fi
    fi
    exit $CURL_EXIT
fi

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
