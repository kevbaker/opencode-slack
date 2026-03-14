#!/bin/bash
set -e

# OpenCode Slack Bridge Installer
# Usage: curl -fsSL https://raw.githubusercontent.com/kevbaker/opencode-slack-bridge/main/install.sh | bash

REPO="kevbaker/opencode-slack-bridge"
INSTALL_DIR="/usr/local/bin"
BINARY_NAME="ask-human"
CONFIG_DIR="$HOME/.config/opencode-slack-bridge"
LOG_DIR="/usr/local/var/log"

echo "🚀 Installing OpenCode Slack Bridge..."
echo ""

# Detect OS and architecture
OS=$(uname -s | tr '[:upper:]' '[:lower:]')
ARCH=$(uname -m)

case "$ARCH" in
    x86_64)
        ARCH="x64"
        ;;
    aarch64|arm64)
        ARCH="arm64"
        ;;
    *)
        echo "❌ Unsupported architecture: $ARCH"
        exit 1
        ;;
esac

case "$OS" in
    darwin)
        PLATFORM="macos"
        ;;
    linux)
        PLATFORM="linux"
        ;;
    *)
        echo "❌ Unsupported OS: $OS"
        exit 1
        ;;
esac

echo "📦 Detected platform: $PLATFORM-$ARCH"
echo ""

# Check for Bun
if ! command -v bun &> /dev/null; then
    echo "❌ Bun is required but not installed."
    echo ""
    echo "Install Bun first:"
    echo "  curl -fsSL https://bun.sh/install | bash"
    echo ""
    exit 1
fi

echo "✓ Bun found: $(bun --version)"
echo ""

# Create temporary directory
TEMP_DIR=$(mktemp -d)
cd "$TEMP_DIR"

echo "📥 Cloning repository..."
git clone --depth 1 "https://github.com/$REPO.git" .
echo "✓ Repository cloned"
echo ""

echo "🔨 Building binary..."
bun install --silent
bun run build:binary
echo "✓ Binary compiled"
echo ""

# Install binary
echo "📦 Installing binary to $INSTALL_DIR..."
if [ -w "$INSTALL_DIR" ]; then
    mv "$BINARY_NAME" "$INSTALL_DIR/"
else
    sudo mv "$BINARY_NAME" "$INSTALL_DIR/"
fi
echo "✓ Binary installed"
echo ""

# Create config directory and example config
echo "📁 Setting up configuration..."
mkdir -p "$HOME/.ask-human"

if [ ! -f "$HOME/.ask-human/config" ]; then
    cp config.example "$HOME/.ask-human/config"
    echo "✓ Created config file: ~/.ask-human/config"
    echo "  ⚠️  Edit this file with your Slack tokens before starting!"
else
    echo "✓ Config file already exists: ~/.ask-human/config"
fi
echo ""

# Copy daemon configs
echo "📋 Installing daemon configurations..."
if [ "$PLATFORM" = "macos" ]; then
    DAEMON_FILE="$HOME/Library/LaunchAgents/com.opencode.slack-bridge.plist"
    mkdir -p "$HOME/Library/LaunchAgents"
    cp daemon/com.opencode.slack-bridge.plist "$DAEMON_FILE"
    echo "✓ LaunchAgent installed to $DAEMON_FILE"
elif [ "$PLATFORM" = "linux" ]; then
    DAEMON_FILE="/etc/systemd/system/opencode-slack-bridge.service"
    sudo cp daemon/opencode-slack-bridge.service "$DAEMON_FILE"
    echo "✓ Systemd service installed to $DAEMON_FILE"
fi
echo ""

# Create log directory
if [ ! -w "$LOG_DIR" ]; then
    echo "📁 Creating log directory..."
    sudo mkdir -p "$LOG_DIR"
    sudo chmod 755 "$LOG_DIR"
    echo "✓ Log directory created"
    echo ""
fi

# Install OpenCode tool
if [ -d "$HOME/.opencode/tools" ]; then
    echo "🔧 Installing OpenCode tool..."
    cp src/tool.ts "$HOME/.opencode/tools/ask-human.ts"
    echo "✓ OpenCode tool installed to ~/.opencode/tools/ask-human.ts"
    echo ""
else
    echo "⚠️  OpenCode tools directory not found"
    echo "   To install the tool manually later:"
    echo "   cp src/tool.ts ~/.opencode/tools/ask-human.ts"
    echo ""
fi

# Cleanup
cd /
rm -rf "$TEMP_DIR"

echo "✅ Installation complete!"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📝 Next steps:"
echo ""
echo "1. Configure your Slack tokens:"
echo "   Edit: ~/.ask-human/config"
echo "   Replace the placeholder values with your actual Slack tokens"
echo ""
echo "2. Get your Slack tokens:"
echo "   - Create Slack app: https://api.slack.com/apps"
echo "   - Enable Socket Mode and get app token (xapp-...)"
echo "   - Install app to workspace and get bot token (xoxb-...)"
echo "   - Get channel ID from Slack channel details"
echo ""
if [ "$PLATFORM" = "macos" ]; then
    echo "3. Start the daemon:"
    echo "   launchctl load $DAEMON_FILE"
    echo ""
    echo "4. Check status:"
    echo "   launchctl list | grep slack-bridge"
    echo ""
    echo "5. View logs:"
    echo "   tail -f $LOG_DIR/opencode-slack-bridge.log"
    echo ""
    echo "6. Stop the daemon:"
    echo "   launchctl unload $DAEMON_FILE"
elif [ "$PLATFORM" = "linux" ]; then
    echo "3. Reload systemd and start the service:"
    echo "   sudo systemctl daemon-reload"
    echo "   sudo systemctl enable opencode-slack-bridge"
    echo "   sudo systemctl start opencode-slack-bridge"
    echo ""
    echo "4. Check status:"
    echo "   sudo systemctl status opencode-slack-bridge"
    echo ""
    echo "5. View logs:"
    echo "   sudo journalctl -u opencode-slack-bridge -f"
    echo ""
    echo "6. Stop the daemon:"
    echo "   sudo systemctl stop opencode-slack-bridge"
fi
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📚 Full documentation: https://github.com/$REPO"
echo ""
