#!/usr/bin/env bash

set -e

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🔍 Testing Slack Connection${NC}"
echo ""

# Load .env
if [ ! -f .env ]; then
    echo -e "${RED}✗${NC} .env file not found"
    exit 1
fi

source .env

# Test 1: Verify tokens are loaded
echo "1. Environment variables:"
echo -n "   SLACK_BOT_TOKEN: "
if [ -n "$SLACK_BOT_TOKEN" ]; then
    echo -e "${GREEN}✓${NC} Loaded (${#SLACK_BOT_TOKEN} chars)"
else
    echo -e "${RED}✗${NC} Not loaded"
    exit 1
fi

echo -n "   SLACK_APP_TOKEN: "
if [ -n "$SLACK_APP_TOKEN" ]; then
    echo -e "${GREEN}✓${NC} Loaded (${#SLACK_APP_TOKEN} chars)"
else
    echo -e "${RED}✗${NC} Not loaded"
    exit 1
fi

echo -n "   SLACK_CHANNEL_ID: "
if [ -n "$SLACK_CHANNEL_ID" ]; then
    echo -e "${GREEN}✓${NC} $SLACK_CHANNEL_ID"
else
    echo -e "${RED}✗${NC} Not loaded"
    exit 1
fi

echo ""

# Test 2: Test Slack API with bot token
echo "2. Testing Slack API connection..."
echo -n "   Calling auth.test: "

AUTH_RESPONSE=$(curl -s -X POST https://slack.com/api/auth.test \
  -H "Authorization: Bearer $SLACK_BOT_TOKEN" \
  -H "Content-Type: application/x-www-form-urlencoded")

AUTH_OK=$(echo "$AUTH_RESPONSE" | grep -o '"ok":[^,}]*' | cut -d':' -f2)

if [ "$AUTH_OK" = "true" ]; then
    echo -e "${GREEN}✓${NC} Bot token is valid"
    
    # Extract bot name
    BOT_USER=$(echo "$AUTH_RESPONSE" | grep -o '"user":"[^"]*"' | cut -d'"' -f4)
    TEAM=$(echo "$AUTH_RESPONSE" | grep -o '"team":"[^"]*"' | cut -d'"' -f4)
    
    echo "   Bot user: $BOT_USER"
    echo "   Team: $TEAM"
else
    echo -e "${RED}✗${NC} Bot token is invalid"
    ERROR=$(echo "$AUTH_RESPONSE" | grep -o '"error":"[^"]*"' | cut -d'"' -f4)
    echo "   Error: $ERROR"
    echo ""
    echo "Full response:"
    echo "$AUTH_RESPONSE" | jq '.' 2>/dev/null || echo "$AUTH_RESPONSE"
    exit 1
fi

echo ""

# Test 3: Check channel access
echo "3. Testing channel access..."
echo -n "   Checking if bot can access channel: "

CHANNEL_RESPONSE=$(curl -s -X POST https://slack.com/api/conversations.info \
  -H "Authorization: Bearer $SLACK_BOT_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"channel\":\"$SLACK_CHANNEL_ID\"}")

CHANNEL_OK=$(echo "$CHANNEL_RESPONSE" | grep -o '"ok":[^,}]*' | cut -d':' -f2)

if [ "$CHANNEL_OK" = "true" ]; then
    echo -e "${GREEN}✓${NC} Bot can access channel"
    
    CHANNEL_NAME=$(echo "$CHANNEL_RESPONSE" | grep -o '"name":"[^"]*"' | head -1 | cut -d'"' -f4)
    IS_MEMBER=$(echo "$CHANNEL_RESPONSE" | grep -o '"is_member":[^,}]*' | cut -d':' -f2)
    
    echo "   Channel: #$CHANNEL_NAME"
    echo -n "   Bot is member: "
    
    if [ "$IS_MEMBER" = "true" ]; then
        echo -e "${GREEN}✓${NC} Yes"
    else
        echo -e "${YELLOW}⚠${NC} No - bot needs to be invited!"
        echo ""
        echo -e "${YELLOW}Action needed:${NC}"
        echo "   1. Open Slack and go to #$CHANNEL_NAME"
        echo "   2. Type: @$BOT_USER"
        echo "   3. Click 'Invite to Channel'"
        echo ""
        exit 1
    fi
else
    echo -e "${RED}✗${NC} Cannot access channel"
    ERROR=$(echo "$CHANNEL_RESPONSE" | grep -o '"error":"[^"]*"' | cut -d'"' -f4)
    echo "   Error: $ERROR"
    echo ""
    
    if [ "$ERROR" = "channel_not_found" ]; then
        echo -e "${YELLOW}Possible issues:${NC}"
        echo "   - Channel ID is wrong"
        echo "   - Bot doesn't have access to the channel"
        echo ""
        echo "To find the correct Channel ID:"
        echo "   1. Open Slack"
        echo "   2. Right-click the channel"
        echo "   3. View channel details"
        echo "   4. Copy Channel ID from bottom"
    fi
    
    echo ""
    echo "Full response:"
    echo "$CHANNEL_RESPONSE" | jq '.' 2>/dev/null || echo "$CHANNEL_RESPONSE"
    exit 1
fi

echo ""

# Test 4: Try sending a test message
echo "4. Testing message sending..."
echo -n "   Sending test message: "

MESSAGE_RESPONSE=$(curl -s -X POST https://slack.com/api/chat.postMessage \
  -H "Authorization: Bearer $SLACK_BOT_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{
    \"channel\":\"$SLACK_CHANNEL_ID\",
    \"text\":\"🧪 Test message from opencode-slack-bridge setup\",
    \"mrkdwn\":true
  }")

MESSAGE_OK=$(echo "$MESSAGE_RESPONSE" | grep -o '"ok":[^,}]*' | cut -d':' -f2)

if [ "$MESSAGE_OK" = "true" ]; then
    echo -e "${GREEN}✓${NC} Message sent successfully!"
    echo ""
    echo -e "${GREEN}✅ All Slack tests passed!${NC}"
    echo ""
    echo "Check your Slack channel - you should see the test message."
    echo ""
else
    echo -e "${RED}✗${NC} Failed to send message"
    ERROR=$(echo "$MESSAGE_RESPONSE" | grep -o '"error":"[^"]*"' | cut -d'"' -f4)
    echo "   Error: $ERROR"
    echo ""
    
    case "$ERROR" in
        "not_in_channel")
            echo -e "${YELLOW}Fix:${NC} Invite bot to channel"
            echo "   1. Open Slack and go to your channel"
            echo "   2. Type: @$BOT_USER"
            echo "   3. Click 'Invite to Channel'"
            ;;
        "missing_scope")
            echo -e "${YELLOW}Fix:${NC} Add missing scope to bot"
            echo "   1. Go to https://api.slack.com/apps"
            echo "   2. Select your app"
            echo "   3. OAuth & Permissions → Bot Token Scopes"
            echo "   4. Add: chat:write"
            echo "   5. Reinstall app to workspace"
            ;;
        *)
            echo "Full response:"
            echo "$MESSAGE_RESPONSE" | jq '.' 2>/dev/null || echo "$MESSAGE_RESPONSE"
            ;;
    esac
    
    exit 1
fi
