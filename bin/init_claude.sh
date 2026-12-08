#!/usr/bin/env bash

#set -euo pipefail

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
WORKSPACE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# ---------------------------------------------------------------------------
# Verify that this script is sourced
# ---------------------------------------------------------------------------

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    echo "ERROR: This script must be executed with source command!" >&2
    echo "Example:" >&2
    echo "    source $SCRIPT_DIR/init_claude.sh" >&2
    echo ""
    exit 1
fi

VENV_NAME=.venv_claude
VENV_HOME="$WORKSPACE_DIR/claude/$VENV_NAME"
REQ_FILE="$SCRIPT_DIR/requirements.txt"
PYTHON_ACTIVATION_CMD="$VENV_HOME/bin/activate"

WORKSPACE_TMP=/tmp/workspace_tmp

# Claude installation directory
CLAUDE_DIR="$WORKSPACE_DIR/claude"
CLAUDE_BIN="$CLAUDE_DIR/bin/claude"

# Node.js installation directory
NODE_DIR="$CLAUDE_DIR/node"
NODE_VERSION="22.11.0"  # LTS version
REQUIRED_NODE_MAJOR=22

echo "Current directory: $WORKSPACE_DIR"
echo "Python virtual environment dir: $VENV_HOME"
echo "Claude directory: $CLAUDE_DIR"
echo ""

# ---------------------------------------------------------------------------
# Workspace temporary directory
# ---------------------------------------------------------------------------

if [ ! -d "$WORKSPACE_TMP" ]; then
    mkdir -p "$WORKSPACE_TMP"
fi

export TEMP="$WORKSPACE_TMP"
export TMP="$WORKSPACE_TMP"

# ---------------------------------------------------------------------------
# Python virtual environment
# ---------------------------------------------------------------------------

if [ -n "${VIRTUAL_ENV+x}" ]; then
    echo "Using existing python virtual environment: $VIRTUAL_ENV"
else
    if [ ! -f "$PYTHON_ACTIVATION_CMD" ]; then
        echo "Warning: workspace venv not found at $PYTHON_ACTIVATION_CMD"
        echo "Creating python virtual environment: $VENV_HOME"

        mkdir -p "$CLAUDE_DIR" || return 1

        # Remove the partial venv on failure so the next run retries the setup
        abort_venv_setup() {
            echo "ERROR: $1" >&2
            deactivate 2>/dev/null || true
            rm -rf "$VENV_HOME"
            unset -f abort_venv_setup
        }

        python3 -m venv "$VENV_HOME" || { abort_venv_setup "Failed to create python virtual environment"; return 1; }

        echo "Activating python virtual environment: $PYTHON_ACTIVATION_CMD"
        source "$PYTHON_ACTIVATION_CMD" || { abort_venv_setup "Failed to activate python virtual environment"; return 1; }

        echo "Upgrading pip version"
        pip3 install --upgrade pip || { abort_venv_setup "Failed to upgrade pip"; return 1; }

        if [ -f "$REQ_FILE" ]; then
            echo "Installing python requirements from file:"
            echo "    $REQ_FILE"

            pip3 install -r "$REQ_FILE" || { abort_venv_setup "Failed to install python requirements"; return 1; }
        else
            echo "Note: Requirements file not found at $REQ_FILE"
            echo "Continuing without installing requirements."
        fi

        unset -f abort_venv_setup
        echo "Python virtual environment created and enabled: $VIRTUAL_ENV"
    else
        source "$PYTHON_ACTIVATION_CMD" || { echo "ERROR: Failed to activate python virtual environment" >&2; return 1; }
        echo "Python virtual environment enabled: $VIRTUAL_ENV"
    fi
fi

echo ""

# ---------------------------------------------------------------------------
# Check for npm and Node.js version
# ---------------------------------------------------------------------------

NEED_LOCAL_NODE=false

if ! command -v node &> /dev/null; then
    echo "Node.js is not installed."
    NEED_LOCAL_NODE=true
else
    NODE_CURRENT_VERSION=$(node --version | cut -d'v' -f2)
    NODE_CURRENT_MAJOR=$(echo "$NODE_CURRENT_VERSION" | cut -d'.' -f1)

    echo "Current Node.js version: v$NODE_CURRENT_VERSION"

    if [ "$NODE_CURRENT_MAJOR" -lt "$REQUIRED_NODE_MAJOR" ]; then
        echo "WARNING: Claude Code requires Node.js >= v${REQUIRED_NODE_MAJOR}.0.0"
        echo "Current version v$NODE_CURRENT_VERSION is too old."
        NEED_LOCAL_NODE=true
    fi
fi

if [ "$NEED_LOCAL_NODE" = true ]; then
    if [ ! -f "$NODE_DIR/bin/node" ]; then
        echo ""
        echo "Installing Node.js v$NODE_VERSION locally to:"
        echo "    $NODE_DIR"
        echo ""

        mkdir -p "$CLAUDE_DIR" || return 1

        # Detect architecture
        ARCH=$(uname -m)
        case $ARCH in
            x86_64)
                NODE_ARCH="x64"
                ;;
            aarch64|arm64)
                NODE_ARCH="arm64"
                ;;
            *)
                echo "ERROR: Unsupported architecture: $ARCH" >&2
                return 1
                ;;
        esac

        NODE_TARBALL="node-v${NODE_VERSION}-linux-${NODE_ARCH}.tar.xz"
        NODE_URL="https://nodejs.org/dist/v${NODE_VERSION}/${NODE_TARBALL}"

        echo "Downloading Node.js from:"
        echo "    $NODE_URL"
        echo ""

        NODE_TARBALL_PATH="$CLAUDE_DIR/$NODE_TARBALL"
        NODE_EXTRACTED_DIR="$CLAUDE_DIR/node-v${NODE_VERSION}-linux-${NODE_ARCH}"

        # Remove partial downloads/extractions on failure so the next run retries
        if ! curl -fsSL "$NODE_URL" -o "$NODE_TARBALL_PATH" \
            || ! { echo "Extracting Node.js..."; tar -xf "$NODE_TARBALL_PATH" -C "$CLAUDE_DIR"; } \
            || ! mv "$NODE_EXTRACTED_DIR" "$NODE_DIR"; then
            echo "ERROR: Failed to download or install Node.js from $NODE_URL" >&2
            rm -rf "$NODE_TARBALL_PATH" "$NODE_EXTRACTED_DIR" "$NODE_DIR"
            return 1
        fi
        rm -f "$NODE_TARBALL_PATH"

        echo "Node.js v$NODE_VERSION installed successfully."
    else
        echo "Using local Node.js installation at: $NODE_DIR"
    fi

    # Add local Node to PATH
    export PATH="$NODE_DIR/bin:$PATH"

    echo ""
    echo "Node.js version:"
    node --version
    echo "npm version:"
    npm --version
fi

echo ""

# ---------------------------------------------------------------------------
# Claude Code
# ---------------------------------------------------------------------------

echo "Claude installation directory: $CLAUDE_DIR"

if [ ! -x "$CLAUDE_BIN" ]; then
    echo "Claude Code not found."
    echo "Installing Claude Code to:"
    echo "    $CLAUDE_DIR"
    echo ""

    mkdir -p "$CLAUDE_DIR" || return 1

    # Use a custom npm global prefix.
    #
    # This causes npm to install:
    #
    #   $CLAUDE_DIR/bin/claude
    #
    # instead of:
    #
    #   $CLAUDE_DIR/node_modules/.bin/claude
    #
    if npm install --global --prefix "$CLAUDE_DIR" @anthropic-ai/claude-code; then
        echo ""
        echo "Claude Code installed successfully."
    else
        echo ""
        echo "WARNING: npm install failed, possibly due to SSL certificate issues."
        echo "Retrying with SSL verification disabled..."
        echo ""

        if npm install --global --prefix "$CLAUDE_DIR" --strict-ssl=false @anthropic-ai/claude-code; then
            echo ""
            echo "Claude Code installed successfully (with SSL verification disabled)."
            echo ""
            echo "NOTE: For security, consider fixing SSL certificates on your system."
            echo "To fix permanently, run:"
            echo "  sudo apt update && sudo apt install ca-certificates"
            echo "  sudo update-ca-certificates"
        else
            echo ""
            echo "ERROR: Failed to install Claude Code even with SSL verification disabled." >&2
            return 1
        fi
    fi
else
    echo "Claude Code already installed:"
    echo "    $CLAUDE_BIN"
fi

# ---------------------------------------------------------------------------
# Add Claude to PATH
# ---------------------------------------------------------------------------

export PATH="$CLAUDE_DIR/bin:$PATH"

echo ""
echo "Claude directory: $CLAUDE_DIR"
echo "Claude executable: $CLAUDE_BIN"
echo ""

# ---------------------------------------------------------------------------
# Verify Claude executable
# ---------------------------------------------------------------------------

if [ ! -x "$CLAUDE_BIN" ]; then
    echo "ERROR: Claude executable was not found after installation:" >&2
    echo "    $CLAUDE_BIN" >&2
    echo ""

    echo "Contents of Claude directory:" >&2
    ls -la "$CLAUDE_DIR" >&2 || true

    echo ""
    echo "Contents of Claude bin directory:" >&2
    ls -la "$CLAUDE_DIR/bin" >&2 || true

    echo ""
    echo "Contents of Claude lib directory:" >&2
    ls -la "$CLAUDE_DIR/lib" >&2 || true

    return 1
fi

# ---------------------------------------------------------------------------
# Show Claude version
# ---------------------------------------------------------------------------

echo "Claude version:"
"$CLAUDE_BIN" --version
echo ""

# ---------------------------------------------------------------------------
# Start Claude
# ---------------------------------------------------------------------------

cd "$WORKSPACE_DIR" || return 1

#exec "$CLAUDE_BIN" "$@"
echo "claude launch cmd (select session to continue): claude --resume"
echo "claude launch cmd (continue most recent session): claude --continue"
