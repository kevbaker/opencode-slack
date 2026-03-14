#!/usr/bin/env bash

set -e

echo "🛠️  Installing ask-human tool for OpenCode..."
echo ""

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Determine OpenCode tools directory
TOOLS_DIR="$HOME/.config/opencode/tools"

# Create directory if it doesn't exist
if [ ! -d "$TOOLS_DIR" ]; then
    echo "Creating OpenCode tools directory..."
    mkdir -p "$TOOLS_DIR"
fi

# Copy tool file
if [ -f "src/tool.ts" ]; then
    cp src/tool.ts "$TOOLS_DIR/ask-human.ts"
    echo -e "${GREEN}✓${NC} Installed tool to $TOOLS_DIR/ask-human.ts"
else
    echo -e "${YELLOW}⚠${NC} Could not find src/tool.ts. Make sure you're in the project root."
    exit 1
fi

echo ""
echo "✅ Installation complete!"
echo ""
echo "Next steps:"
echo "  1. Make sure the bridge is running: bun src/bridge.ts"
echo "  2. Restart OpenCode to load the new tool"
echo "  3. The AI can now use ask-human(...) to request decisions"
echo ""
echo "Example usage in OpenCode:"
echo '  ask-human({ question: "Should I proceed with deployment?" })'
echo ""
