#!/usr/bin/env bash

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

BRIDGE_URL="http://127.0.0.1:3030"

echo -e "${BLUE}🧪 Simple Bridge Test${NC}"
echo ""

# Send question
echo "1. Sending question..."
RESPONSE=$(curl -s -X POST "${BRIDGE_URL}/ask" \
  -H "Content-Type: application/json" \
  -d '{"question":"Simple test - reply with OK","context":"Testing"}')

QUESTION_ID=$(echo "$RESPONSE" | grep -o '"questionId":"[^"]*"' | cut -d'"' -f4)
echo -e "   ${GREEN}✓${NC} Question ID: $QUESTION_ID"
echo ""

# Show instructions
echo "2. Go to Slack #opencode:"
echo "   - Find the bot's message"
echo "   - Click 💬 (reply in thread)"
echo "   - Type: OK"
echo "   - Send"
echo ""
echo "3. When ready, press Enter to check for reply..."
read -r

# Poll for reply with retries
echo "4. Checking for reply..."
for i in {1..10}; do
    REPLY=$(curl -s "${BRIDGE_URL}/reply?questionId=${QUESTION_ID}&timeout=2000")
    STATUS=$(echo "$REPLY" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)
    
    if [ "$STATUS" = "answered" ]; then
        REPLY_TEXT=$(echo "$REPLY" | grep -o '"reply":"[^"]*"' | cut -d'"' -f4)
        echo -e "   ${GREEN}✓${NC} Reply received: $REPLY_TEXT"
        echo ""
        echo -e "${GREEN}✅ Test successful!${NC}"
        exit 0
    fi
    
    echo "   Attempt $i/10 - no reply yet, waiting..."
    sleep 2
done

echo ""
echo -e "${YELLOW}⏱️  No reply received after 10 attempts${NC}"
echo ""
echo "Checking database..."
DB_RESULT=$(sqlite3 bridge.db "SELECT reply, status FROM questions WHERE id = '${QUESTION_ID}';" 2>/dev/null || echo "")
if [ -n "$DB_RESULT" ]; then
    echo "Database: $DB_RESULT"
fi
