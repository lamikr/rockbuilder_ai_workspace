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

ask_yes_no() {
    if [ ! -t 0 ]; then
        echo "Not running interactively, answering 'no' to: $1"
        return 1
    fi
    local answer
    read -r -p "$1 [y/N] " answer
    [[ "$answer" =~ ^[Yy]$ ]]
}

NODE_BEFORE=$(tool_version node)
NPM_BEFORE=$(tool_version npm)
CLAUDE_BEFORE=$(claude_version)

# ---------------------------------------------------------------------------
# Check for updates
# ---------------------------------------------------------------------------

UPDATE_NODE=false
UPDATE_NPM=false
UPDATE_CLAUDE=false

echo "Checking for updates..."

if [ "$USING_LOCAL_NODE" = true ]; then
    NODE_LATEST=$(curl -fsSL https://nodejs.org/dist/index.json 2>/dev/null \
        | grep -o "\"version\":\"v${REQUIRED_NODE_MAJOR}\.[0-9]*\.[0-9]*\"" \
        | head -n 1 | cut -d'"' -f4 || true)
    NPM_LATEST=$(npm view npm version 2>/dev/null || true)

    if [ -z "$NODE_LATEST" ]; then
        echo "Could not determine the latest Node.js v${REQUIRED_NODE_MAJOR}.x version, skipping Node.js."
    elif [ "$NODE_LATEST" != "$NODE_BEFORE" ]; then
        UPDATE_NODE=true
    fi

    if [ -z "$NPM_LATEST" ]; then
        echo "Could not determine the latest npm version, skipping npm."
    elif [ "$NPM_LATEST" != "$NPM_BEFORE" ]; then
        UPDATE_NPM=true
    fi
else
    echo "Using system Node.js ($NODE_BEFORE) and npm ($NPM_BEFORE), not managed by this script."
fi

CLAUDE_INSTALLED=""
if [ -x "$CLAUDE_BIN" ]; then
    CLAUDE_INSTALLED=$("$CLAUDE_BIN" --version 2>/dev/null | awk '{print $1}' || true)
fi
CLAUDE_LATEST=$(npm view @anthropic-ai/claude-code version 2>/dev/null || true)

if [ -z "$CLAUDE_LATEST" ]; then
    echo "Could not determine the latest Claude Code version, skipping Claude Code."
elif [ "$CLAUDE_LATEST" != "$CLAUDE_INSTALLED" ]; then
    UPDATE_CLAUDE=true
fi

echo ""

if [ "$UPDATE_NODE" = false ] && [ "$UPDATE_NPM" = false ] && [ "$UPDATE_CLAUDE" = false ]; then
    echo "Everything is up to date."
else
    echo "Updates available (current -> new):"
    [ "$UPDATE_NODE" = true ]   && echo "  node:   $NODE_BEFORE -> $NODE_LATEST (local install in $NODE_DIR)"
    [ "$UPDATE_NPM" = true ]    && echo "  npm:    $NPM_BEFORE -> $NPM_LATEST (local install in $NODE_DIR)"
    [ "$UPDATE_CLAUDE" = true ] && echo "  claude: ${CLAUDE_INSTALLED:-not installed} -> $CLAUDE_LATEST (in $CLAUDE_DIR)"
    echo ""

    if ask_yes_no "Install these updates?"; then
        # -------------------------------------------------------------------
        # Node.js (bundles its own npm)
        # -------------------------------------------------------------------
        if [ "$UPDATE_NODE" = true ]; then
            case "$(uname -m)" in
                x86_64) NODE_ARCH="x64" ;;
                aarch64|arm64) NODE_ARCH="arm64" ;;
                *) echo "ERROR: Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
            esac

            NODE_NAME="node-${NODE_LATEST}-linux-${NODE_ARCH}"
            TMP_DIR=$(mktemp -d)
            trap 'rm -rf "$TMP_DIR"' EXIT

            echo "Downloading https://nodejs.org/dist/${NODE_LATEST}/${NODE_NAME}.tar.xz"
            curl -fsSL "https://nodejs.org/dist/${NODE_LATEST}/${NODE_NAME}.tar.xz" -o "$TMP_DIR/node.tar.xz"
            tar -xf "$TMP_DIR/node.tar.xz" -C "$TMP_DIR"

            rm -rf "$NODE_DIR.old"
            mv "$NODE_DIR" "$NODE_DIR.old"
            mv "$TMP_DIR/$NODE_NAME" "$NODE_DIR"
            rm -rf "$NODE_DIR.old"
            hash -r
            echo "Node.js updated to $NODE_LATEST"
        fi

        # -------------------------------------------------------------------
        # npm (a new Node.js ships its own npm, which may already be the latest)
        # -------------------------------------------------------------------
        if [ "$UPDATE_NPM" = true ] && [ "$(npm --version)" != "$NPM_LATEST" ]; then
            npm install --global --prefix "$NODE_DIR" "npm@$NPM_LATEST"
            hash -r
        fi

        # -------------------------------------------------------------------
        # Claude Code
        # -------------------------------------------------------------------
        if [ "$UPDATE_CLAUDE" = true ]; then
            npm install --global --prefix "$CLAUDE_DIR" "@anthropic-ai/claude-code@$CLAUDE_LATEST"
        fi
    else
        echo "No updates installed."
    fi
fi

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------

echo ""
echo "Versions (before -> after):"
echo "  node:   $NODE_BEFORE -> $(tool_version node)"
echo "  npm:    $NPM_BEFORE -> $(tool_version npm)"
echo "  claude: $CLAUDE_BEFORE -> $(claude_version)"
