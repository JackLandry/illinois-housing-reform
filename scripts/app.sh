#!/usr/bin/env sh
# Purpose: serve the committed static app snapshot on http://127.0.0.1:8000.
# Inputs: app/ files; Python 3 standard library only. Does not rebuild model data.
# Outputs: local HTTP server on port 8000 until interrupted.
# Pipeline position: app viewing only; independent of scripts/rebuild.sh stages.
# Run: sh scripts/app.sh (or open app/index.html directly). Exit: forwards python's server status.
# Serve the app at http://localhost:8000 (or just open app/index.html). Needs only Python 3.
cd "$(dirname "$0")/.." && echo "Open http://localhost:8000" && exec python3 -m http.server 8000 --bind 127.0.0.1 --directory app
