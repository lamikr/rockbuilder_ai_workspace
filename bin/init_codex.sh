#!/usr/bin/env bash

#set -euo pipefail

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
WORKSPACE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# OpenAI Codex installation directory
CODEX_DIR="$WORKSPACE_DIR/codex"
CODEX_BIN="$CODEX_DIR/bin/codex"

VENV_NAME=.venv_codex
VENV_HOME="$CODEX_DIR/$VENV_NAME"
REQ_FILE="$SCRIPT_DIR/requirements.txt"
PYTHON_ACTIVATION_CMD="$VENV_HOME/bin/activate"

WORKSPACE_TMP=/tmp/workspace_tmp

echo "Current directory: $WORKSPACE_DIR"
echo "Python virtual environment dir: $VENV_HOME"
echo "Codex directory: $CODEX_DIR"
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
# Verify that this script is sourced
# ---------------------------------------------------------------------------

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    echo "ERROR: This script must be executed with source command!" >&2
    echo "Example:" >&2
    echo "    source $SCRIPT_DIR/init_codex.sh" >&2
    echo ""
    exit 1
fi

# ---------------------------------------------------------------------------
# Python virtual environment
# ---------------------------------------------------------------------------

if [ -n "${VIRTUAL_ENV+x}" ]; then
    echo "Using existing python virtual environment: $VIRTUAL_ENV"
else
    if [ ! -f "$PYTHON_ACTIVATION_CMD" ]; then
        echo "Warning: workspace venv not found at $PYTHON_ACTIVATION_CMD"
        echo "Creating python virtual environment: $VENV_HOME"

        mkdir -p "$CODEX_DIR"
        python3 -m venv "$VENV_HOME"

        echo "Activating python virtual environment: $PYTHON_ACTIVATION_CMD"
        source "$PYTHON_ACTIVATION_CMD"

        echo "Upgrading pip version"
        pip3 install --upgrade pip

        if [ -f "$REQ_FILE" ]; then
            echo "Installing python requirements from file:"
            echo "    $REQ_FILE"

            pip3 install -r "$REQ_FILE"
        else
            echo "Note: Requirements file not found at $REQ_FILE"
            echo "Continuing without installing requirements."
        fi

        echo "Python virtual environment created and enabled: $VIRTUAL_ENV"
    else
        source "$PYTHON_ACTIVATION_CMD"
        echo "Python virtual environment enabled: $VIRTUAL_ENV"
    fi
fi

echo ""

# ---------------------------------------------------------------------------
# Check for npm
# ---------------------------------------------------------------------------

if ! command -v npm &> /dev/null; then
    echo "ERROR: npm is not installed. OpenAI Codex requires npm to install." >&2
    echo "" >&2
    echo "Please install npm first:" >&2
    echo "  sudo apt install npm" >&2
    echo "" >&2
    echo "Or install Node.js and npm from: https://nodejs.org/" >&2
    return 1
fi

# ---------------------------------------------------------------------------
# OpenAI Codex
# ---------------------------------------------------------------------------

echo "Codex installation directory: $CODEX_DIR"

if [ ! -x "$CODEX_BIN" ]; then
    echo "OpenAI Codex not found."
    echo "Installing OpenAI Codex to:"
    echo "    $CODEX_DIR"
    echo ""

    mkdir -p "$CODEX_DIR"

    # Use a custom npm global prefix.
    #
    # This causes npm to install:
    #
    #   $CODEX_DIR/bin/codex
    #
    # instead of:
    #
    #   $CODEX_DIR/node_modules/.bin/codex
    #
    npm install --global --prefix "$CODEX_DIR" @openai/codex

    echo ""
    echo "OpenAI Codex installed successfully."
else
    echo "OpenAI Codex already installed:"
    echo "    $CODEX_BIN"
fi

# ---------------------------------------------------------------------------
# Add Codex to PATH
# ---------------------------------------------------------------------------

export PATH="$CODEX_DIR/bin:$PATH"

echo ""
echo "Codex directory: $CODEX_DIR"
echo "Codex executable: $CODEX_BIN"
echo ""

# ---------------------------------------------------------------------------
# Verify Codex executable
# ---------------------------------------------------------------------------

if [ ! -x "$CODEX_BIN" ]; then
    echo "ERROR: Codex executable was not found after installation:" >&2
    echo "    $CODEX_BIN" >&2
    echo ""

    echo "Contents of Codex directory:" >&2
    ls -la "$CODEX_DIR" >&2 || true

    echo ""
    echo "Contents of Codex bin directory:" >&2
    ls -la "$CODEX_DIR/bin" >&2 || true

    echo ""
    echo "Contents of Codex lib directory:" >&2
    ls -la "$CODEX_DIR/lib" >&2 || true

    return 1
fi

# ---------------------------------------------------------------------------
# Show Codex version
# ---------------------------------------------------------------------------

echo "Codex version:"
"$CODEX_BIN" --version
echo ""

# ---------------------------------------------------------------------------
# Start Codex
# ---------------------------------------------------------------------------

cd "$WORKSPACE_DIR"

#exec "$CODEX_BIN" "$@"
echo "codex launch cmd: codex resume"
