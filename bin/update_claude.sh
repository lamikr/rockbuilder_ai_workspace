#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
WORKSPACE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CLAUDE_DIR="$WORKSPACE_DIR/claude"
CLAUDE_BIN="$CLAUDE_DIR/bin/claude"
NODE_DIR="$CLAUDE_DIR/node"
REQUIRED_NODE_MAJOR=22

# Use the locally installed Node.js if init_claude.sh had to install one
USING_LOCAL_NODE=false
if [ -x "$NODE_DIR/bin/node" ]; then
    USING_LOCAL_NODE=true
    export PATH="$NODE_DIR/bin:$PATH"
fi

tool_version() {
    if command -v "$1" &> /dev/null; then
        "$1" --version 2>/dev/null | head -n 1
    else
        echo "not installed"
    fi
}

claude_version() {
    if [ -x "$CLAUDE_BIN" ]; then
        "$CLAUDE_BIN" --version 2>/dev/null | head -n 1
    else
        echo "not installed"
    fi
}

NODE_BEFORE=$(tool_version node)
NPM_BEFORE=$(tool_version npm)
CLAUDE_BEFORE=$(claude_version)

# ---------------------------------------------------------------------------
# Node.js update check (only for the local installation under claude/node)
# ---------------------------------------------------------------------------

if [ "$USING_LOCAL_NODE" = true ]; then
    CURRENT_NODE="$(node --version)"
    LATEST_NODE=$(curl -fsSL https://nodejs.org/dist/index.json 2>/dev/null \
        | grep -o "\"version\":\"v${REQUIRED_NODE_MAJOR}\.[0-9]*\.[0-9]*\"" \
        | head -n 1 | cut -d'"' -f4 || true)

    if [ -z "$LATEST_NODE" ]; then
        echo "Could not determine the latest Node.js v${REQUIRED_NODE_MAJOR}.x version, skipping Node.js update check."
    elif [ "$LATEST_NODE" = "$CURRENT_NODE" ]; then
        echo "Local Node.js is up to date: $CURRENT_NODE"
    else
        echo "Newer Node.js available: $LATEST_NODE (local: $CURRENT_NODE)"
        if [ -t 0 ]; then
            read -r -p "Update local Node.js (and its bundled npm) in $NODE_DIR? [y/N] " ANSWER
        else
            ANSWER="n"
            echo "Not running interactively, skipping Node.js update."
        fi

        if [[ "$ANSWER" =~ ^[Yy]$ ]]; then
            case "$(uname -m)" in
                x86_64) NODE_ARCH="x64" ;;
                aarch64|arm64) NODE_ARCH="arm64" ;;
                *) echo "ERROR: Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
            esac

            NODE_NAME="node-${LATEST_NODE}-linux-${NODE_ARCH}"
            TMP_DIR=$(mktemp -d)
            trap 'rm -rf "$TMP_DIR"' EXIT

            echo "Downloading https://nodejs.org/dist/${LATEST_NODE}/${NODE_NAME}.tar.xz"
            curl -fsSL "https://nodejs.org/dist/${LATEST_NODE}/${NODE_NAME}.tar.xz" -o "$TMP_DIR/node.tar.xz"
            tar -xf "$TMP_DIR/node.tar.xz" -C "$TMP_DIR"

            rm -rf "$NODE_DIR.old"
            mv "$NODE_DIR" "$NODE_DIR.old"
            mv "$TMP_DIR/$NODE_NAME" "$NODE_DIR"
            rm -rf "$NODE_DIR.old"
            echo "Node.js updated to $LATEST_NODE"
        else
            echo "Keeping Node.js $CURRENT_NODE"
        fi
    fi
else
    echo "Using system Node.js ($NODE_BEFORE), not managed by this script."
fi

echo ""

# ---------------------------------------------------------------------------
# Claude Code update
# ---------------------------------------------------------------------------

npm install --global --prefix "$CLAUDE_DIR" @anthropic-ai/claude-code@latest

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------

echo ""
echo "Versions (before -> after):"
echo "  node:   $NODE_BEFORE -> $(tool_version node)"
echo "  npm:    $NPM_BEFORE -> $(tool_version npm)"
echo "  claude: $CLAUDE_BEFORE -> $(claude_version)"
