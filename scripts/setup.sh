#!/usr/bin/env sh
# Purpose: create the repository Python virtual environment and install pinned requirements.
# Inputs: Python 3, requirements.txt, and package-index access.
# Outputs: .venv with project dependencies installed.
# Pipeline position: setup prerequisite for Python rebuild/test commands.
# Run: sh scripts/setup.sh. Exit: 0 on completion; set -e returns the failing command's status on error.
# Create a virtualenv and install pinned dependencies (Python 3.14+).
set -eu
cd "$(dirname "$0")/.."
python3 -m venv .venv
.venv/bin/python -m pip install --quiet --upgrade pip
.venv/bin/python -m pip install --quiet -r requirements.txt
echo "Setup complete."
