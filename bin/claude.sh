#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
WORKSPACE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
VENV_NAME=.venv
VENV_HOME=$WORKSPACE_DIR/$VENV_NAME
REQ_FILE="$SCRIPT_DIR/requirements.txt"
PYTHON_ACTIVATION_CMD=$VENV_HOME/bin/activate

echo "Current directory: $WORKSPACE_DIR"
#echo "Script directory: $SCRIPT_DIR"
echo "Python virtual environment dir: $VENV_HOME"
echo ""

# verify that this script is called as sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    echo "ERROR: This script must be executed with source command!" >&2
    echo "Example:" >&2
    echo "    source $SCRIPT_DIR/claude.sh" >&2
    echo ""
    exit 1
fi

if [ -n "${VIRTUAL_ENV+x}" ]; then
    echo "Using existing python virtual environment: $VIRTUAL_ENV"
else
    if [ ! -f $PYTHON_ACTIVATION_CMD ]; then
        echo "Creating python virtual environment: $VENV_HOME"
        python3 -m venv $VENV_HOME
        echo "Activating python virtual environment: $PYTHON_ACTIVATION_CMD"
        source $PYTHON_ACTIVATION_CMD
	echo "Upgrading pip version"
        pip3 install --upgrade pip
	echo "Installing python requirements from file:"
	echo "    $REQ_FILE"
        pip3 install -r $REQ_FILE
        echo "Python virtual environment created and enabled: $VIRTUAL_ENV"
    else
        source $PYTHON_ACTIVATION_CMD
        echo "Python virtual environment enabled: $VIRTUAL_ENV"
    fi
fi

# Check if claude is installed in the venv
if ! pip3 show claude-code &> /dev/null; then
    echo "Claude not found in virtual environment. Installing..."
    pip3 install claude-code
    echo "Claude installed successfully."
fi
echo ""

cd "$WORKSPACE_DIR"
exec claude "$@"

