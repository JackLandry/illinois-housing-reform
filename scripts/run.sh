#!/usr/bin/env sh
# Purpose: launch the committed interactive app snapshot using scripts/app.sh.
# Inputs: app/ files and Python 3; no model inputs are generated.
# Outputs: local HTTP server on 127.0.0.1:8000.
# Pipeline position: interactive app only; no rebuild stage.
# Run: sh scripts/run.sh. Exit: execs scripts/app.sh and forwards its status.
# Run the committed interactive app snapshot; this does not rebuild the models.
set -eu
cd "$(dirname "$0")/.."
exec sh scripts/app.sh
