#!/usr/bin/env bash

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}🔍 Finding Your Slack Channels${NC}"
echo ""

# Load .env
if [ ! -f .env ]; then
    echo "Error: .env file not found"
    exit 1
fi

source .env

if [ -z "$SLACK_BOT_TOKEN" ]; then
    echo "Error: SLACK_BOT_TOKEN not set in .env"
    exit 1
fi

echo "Fetching channels your bot can see..."
echo ""

# Get list of channels
RESPONSE=$(curl -s -X POST https://slack.com/api/conversations.list \
  -H "Authorization: Bearer $SLACK_BOT_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "types": "public_channel,private_channel",
    "limit": 100
  }')

OK=$(echo "$RESPONSE" | grep -o '"ok":[^,}]*' | cut -d':' -f2)

if [ "$OK" != "true" ]; then
    echo "Error fetching channels:"
    echo "$RESPONSE" | jq '.' 2>/dev/null || echo "$RESPONSE"
    exit 1
fi

echo -e "${GREEN}Available Channels:${NC}"
echo ""
printf "%-15s %-25s %s\n" "CHANNEL ID" "NAME" "MEMBER?"
printf "%-15s %-25s %s\n" "----------" "----" "-------"

# Parse and display channels
echo "$RESPONSE" | jq -r '.channels[] | "\(.id)|\(.name)|\(.is_member)"' 2>/dev/null | while IFS='|' read -r id name is_member; do
    if [ "$is_member" = "true" ]; then
        member_status="${GREEN}✓ Yes${NC}"
    else
        member_status="No (invite bot first)"
    fi
    printf "%-15s %-25s %s\n" "$id" "#$name" "$member_status"
done

echo ""
echo -e "${YELLOW}To use a channel:${NC}"
echo "1. Pick a channel from the list above"
echo "2. If 'MEMBER?' is 'No', invite the bot:"
echo "   - Open Slack and go to that channel"
echo "   - Type: @opencode_bridge"
echo "   - Click 'Invite to Channel'"
echo "3. Copy the CHANNEL ID"
echo "4. Update .env:"
echo "   SLACK_CHANNEL_ID=<paste-channel-id-here>"
echo ""
