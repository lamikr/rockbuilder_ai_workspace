#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
WORKSPACE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CODEX_DIR="$WORKSPACE_DIR/codex"
CODEX_BIN="$CODEX_DIR/bin/codex"

tool_version() {
    if command -v "$1" &> /dev/null; then
        "$1" --version 2>/dev/null | head -n 1
    else
        echo "not installed"
    fi
}

codex_version() {
    if [ -x "$CODEX_BIN" ]; then
        "$CODEX_BIN" --version 2>/dev/null | head -n 1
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

if ! command -v npm &> /dev/null; then
    echo "ERROR: npm is not installed. OpenAI Codex requires npm to install." >&2
    exit 1
fi

NODE_BEFORE=$(tool_version node)
NPM_BEFORE=$(tool_version npm)
CODEX_BEFORE=$(codex_version)

# ---------------------------------------------------------------------------
# Check for updates
# ---------------------------------------------------------------------------

echo "Checking for updates..."
echo "Using system Node.js ($NODE_BEFORE) and npm ($NPM_BEFORE), not managed by this script."

CODEX_INSTALLED=""
if [ -x "$CODEX_BIN" ]; then
    CODEX_INSTALLED=$("$CODEX_BIN" --version 2>/dev/null | awk '{print $NF}' || true)
fi
CODEX_LATEST=$(npm view @openai/codex version 2>/dev/null || true)

echo ""

if [ -z "$CODEX_LATEST" ]; then
    echo "Could not determine the latest Codex version, nothing to update."
elif [ "$CODEX_LATEST" = "$CODEX_INSTALLED" ]; then
    echo "Everything is up to date."
else
    echo "Updates available (current -> new):"
    echo "  codex: ${CODEX_INSTALLED:-not installed} -> $CODEX_LATEST (in $CODEX_DIR)"
    echo ""

    if ask_yes_no "Install these updates?"; then
        mkdir -p "$CODEX_DIR"
        npm install --global --prefix "$CODEX_DIR" "@openai/codex@$CODEX_LATEST"
    else
        echo "No updates installed."
    fi
fi

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------

echo ""
echo "Versions (before -> after):"
echo "  node:  $NODE_BEFORE -> $(tool_version node)"
echo "  npm:   $NPM_BEFORE -> $(tool_version npm)"
echo "  codex: $CODEX_BEFORE -> $(codex_version)"
