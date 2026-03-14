#!/usr/bin/env bash

# Script to validate .env configuration

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🔍 Checking .env configuration...${NC}"
echo ""

# Check if .env exists
if [ ! -f .env ]; then
    echo -e "${RED}✗${NC} .env file not found!"
    echo ""
    echo "Create it from the template:"
    echo "  cp .env.example .env"
    echo ""
    exit 1
fi

echo -e "${GREEN}✓${NC} .env file exists"
echo ""

# Load .env
source .env 2>/dev/null || true

# Check SLACK_BOT_TOKEN
echo -n "SLACK_BOT_TOKEN: "
if [ -z "$SLACK_BOT_TOKEN" ]; then
    echo -e "${RED}✗ Missing${NC}"
    MISSING=1
elif [[ ! "$SLACK_BOT_TOKEN" =~ ^xoxb- ]]; then
    echo -e "${YELLOW}⚠ Should start with 'xoxb-'${NC} (currently: ${SLACK_BOT_TOKEN:0:10}...)"
    INVALID=1
elif [ ${#SLACK_BOT_TOKEN} -lt 40 ]; then
    echo -e "${YELLOW}⚠ Seems too short${NC} (${#SLACK_BOT_TOKEN} chars, expected ~50-60)"
    INVALID=1
else
    echo -e "${GREEN}✓ Valid${NC} (${#SLACK_BOT_TOKEN} chars)"
fi

# Check SLACK_APP_TOKEN
echo -n "SLACK_APP_TOKEN: "
if [ -z "$SLACK_APP_TOKEN" ]; then
    echo -e "${RED}✗ Missing${NC}"
    MISSING=1
elif [[ ! "$SLACK_APP_TOKEN" =~ ^xapp- ]]; then
    echo -e "${YELLOW}⚠ Should start with 'xapp-'${NC} (currently: ${SLACK_APP_TOKEN:0:10}...)"
    INVALID=1
elif [ ${#SLACK_APP_TOKEN} -lt 60 ]; then
    echo -e "${YELLOW}⚠ Seems too short${NC} (${#SLACK_APP_TOKEN} chars, expected ~80-100)"
    INVALID=1
else
    echo -e "${GREEN}✓ Valid${NC} (${#SLACK_APP_TOKEN} chars)"
fi

# Check SLACK_CHANNEL_ID
echo -n "SLACK_CHANNEL_ID: "
if [ -z "$SLACK_CHANNEL_ID" ]; then
    echo -e "${RED}✗ Missing${NC}"
    MISSING=1
elif [[ ! "$SLACK_CHANNEL_ID" =~ ^[CG] ]]; then
    echo -e "${YELLOW}⚠ Should start with 'C' or 'G'${NC} (currently: $SLACK_CHANNEL_ID)"
    INVALID=1
elif [ ${#SLACK_CHANNEL_ID} -lt 9 ]; then
    echo -e "${YELLOW}⚠ Seems too short${NC} (${#SLACK_CHANNEL_ID} chars, expected ~11)"
    INVALID=1
else
    echo -e "${GREEN}✓ Valid${NC} ($SLACK_CHANNEL_ID)"
fi

# Check BRIDGE_PORT (optional)
echo -n "BRIDGE_PORT: "
if [ -z "$BRIDGE_PORT" ]; then
    echo -e "${BLUE}ℹ Not set (will use default: 3030)${NC}"
else
    echo -e "${GREEN}✓ Set${NC} ($BRIDGE_PORT)"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Summary
if [ -n "$MISSING" ]; then
    echo -e "${RED}✗ Configuration incomplete${NC}"
    echo ""
    echo "Missing tokens need to be added to .env"
    echo "See SLACK_SETUP.md for step-by-step instructions:"
    echo "  https://api.slack.com/apps"
    echo ""
    exit 1
elif [ -n "$INVALID" ]; then
    echo -e "${YELLOW}⚠ Configuration may have issues${NC}"
    echo ""
    echo "Double-check your tokens:"
    echo "  - SLACK_BOT_TOKEN should start with 'xoxb-'"
    echo "  - SLACK_APP_TOKEN should start with 'xapp-'"
    echo "  - SLACK_CHANNEL_ID should start with 'C' or 'G'"
    echo ""
    echo "See SLACK_SETUP.md for instructions"
    echo ""
    exit 1
else
    echo -e "${GREEN}✅ Configuration looks good!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Start the bridge: bun src/bridge.ts"
    echo "  2. Test it: bun run test:manual"
    echo ""
fi
