#!/usr/bin/env sh
# Purpose: run the Python prototype suite followed by JavaScript app tests.
# Inputs: installed Python dependencies, pytest, Node.js, and app test files.
# Outputs: test reports to stdout; no intended data/model changes.
# Pipeline position: verification only, after setup; not an analytical rebuild stage.
# Run: sh scripts/test.sh. Exit: 0 only if both suites pass; set -e stops and returns the failing command status.
# Test the Python prototypes and the committed interactive app snapshot.
set -eu
cd "$(dirname "$0")/.."
PY=.venv/bin/python
[ -x "$PY" ] || PY=python3
"$PY" -m pytest prototypes
node --test app/tests/*.test.js  # file list, not a folder: Node 24 rejects a folder argument
