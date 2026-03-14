#!/usr/bin/env bash

set -e

echo "🚀 opencode-slack-bridge setup script"
echo "======================================"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if Bun is installed
echo "📦 Checking for Bun..."
if command -v bun &> /dev/null; then
    BUN_VERSION=$(bun --version)
    echo -e "${GREEN}✓${NC} Bun is installed (version ${BUN_VERSION})"
else
    echo -e "${YELLOW}⚠${NC} Bun is not installed. Installing Bun..."
    curl -fsSL https://bun.sh/install | bash
    
    # Source the bun environment
    export BUN_INSTALL="$HOME/.bun"
    export PATH="$BUN_INSTALL/bin:$PATH"
    
    if command -v bun &> /dev/null; then
        echo -e "${GREEN}✓${NC} Bun installed successfully!"
    else
        echo -e "${RED}✗${NC} Failed to install Bun. Please install manually from https://bun.sh"
        exit 1
    fi
fi

echo ""

# Check if OpenCode is installed
echo "🤖 Checking for OpenCode..."
if command -v opencode &> /dev/null; then
    OPENCODE_VERSION=$(opencode --version 2>&1 || echo "unknown")
    echo -e "${GREEN}✓${NC} OpenCode is installed (${OPENCODE_VERSION})"
else
    echo -e "${YELLOW}⚠${NC} OpenCode is not installed."
    echo ""
    echo "OpenCode installation options:"
    echo "  1. Install via npm: npm install -g opencode"
    echo "  2. Install via homebrew: brew install opencode"
    echo "  3. Visit: https://opencode.ai/docs/installation"
    echo ""
    read -p "Would you like to install OpenCode via npm now? (y/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        npm install -g opencode
        if command -v opencode &> /dev/null; then
            echo -e "${GREEN}✓${NC} OpenCode installed successfully!"
        else
            echo -e "${RED}✗${NC} Failed to install OpenCode. Please install manually."
            exit 1
        fi
    else
        echo -e "${YELLOW}⚠${NC} Skipping OpenCode installation. You'll need to install it manually to use the tool."
    fi
fi

echo ""

# Install project dependencies
echo "📚 Installing project dependencies..."
bun install

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓${NC} Dependencies installed successfully!"
else
    echo -e "${RED}✗${NC} Failed to install dependencies"
    exit 1
fi

echo ""

# Check for .env file
echo "🔑 Checking environment configuration..."
if [ -f .env ]; then
    echo -e "${GREEN}✓${NC} .env file exists"
else
    echo -e "${YELLOW}⚠${NC} No .env file found. Creating from .env.example..."
    cp .env.example .env
    echo -e "${GREEN}✓${NC} Created .env file"
    echo ""
    echo -e "${YELLOW}⚠ IMPORTANT:${NC} You need to configure your Slack tokens in .env"
    echo "   Edit .env and add:"
    echo "     - SLACK_BOT_TOKEN=xoxb-..."
    echo "     - SLACK_APP_TOKEN=xapp-..."
    echo "     - SLACK_CHANNEL_ID=C..."
    echo ""
    echo "   See README.md for Slack app setup instructions."
fi

echo ""

# Create OpenCode tools directory if it doesn't exist
echo "🛠️  Setting up OpenCode tools directory..."
OPENCODE_TOOLS_DIR="$HOME/.config/opencode/tools"
if [ ! -d "$OPENCODE_TOOLS_DIR" ]; then
    mkdir -p "$OPENCODE_TOOLS_DIR"
    echo -e "${GREEN}✓${NC} Created $OPENCODE_TOOLS_DIR"
else
    echo -e "${GREEN}✓${NC} OpenCode tools directory exists"
fi

echo ""

# Summary
echo "✅ Setup complete!"
echo ""
echo "Next steps:"
echo "  1. Configure Slack tokens in .env (see README.md)"
echo "  2. Run the bridge: bun src/bridge.ts"
echo "  3. Install the tool: cp src/tool.ts ~/.config/opencode/tools/ask-human.ts"
echo "  4. Test it: bun test"
echo ""
echo "For development:"
echo "  - Run with hot reload: bun run dev"
echo "  - Run tests: bun test"
echo "  - Run tests in watch mode: bun test --watch"
echo ""
