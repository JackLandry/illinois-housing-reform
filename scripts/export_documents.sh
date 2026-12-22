#!/usr/bin/env bash
# Purpose: export the written deliverables and the slide deck to PDF, and check their page limits.
# Inputs: docs/MODEL_AND_ASSUMPTIONS.md, docs/POLICY_SCENARIO_COMPARISON.md, docs/submission/source/.
# Outputs: docs/submission/*.pdf.
# Needs: pandoc, pdfinfo (poppler) and Chrome or Chromium (set CHROME to its path if not on macOS).
# Run: bash scripts/export_documents.sh. Exit: nonzero if a PDF is over its limit in the Official Rules (section 7a).
set -euo pipefail
cd "$(dirname "$0")/.."
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
OUT=docs/submission; SRC=$PWD/$OUT/source; TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

print_pdf() { # html file, pdf file, page limit
  "$CHROME" --headless --disable-gpu --no-pdf-header-footer --user-data-dir="$TMP/profile" --print-to-pdf="$PWD/$2" "file://$1" 2>/dev/null
  pages=$(pdfinfo "$2" | awk '/^Pages/ {print $2}')
  echo "$2: $pages pages (limit $3)"
  [ "$pages" -le "$3" ]
}
document() { # markdown file, pdf name, page limit
  local extra=(); [ -f "$SRC/$2.css" ] && extra=(--css="file://$SRC/$2.css")
  pandoc "docs/$1.md" -f gfm -t html5 -s --metadata title="$2" --lua-filter="$SRC/links.lua" --css="file://$SRC/print.css" ${extra[@]+"${extra[@]}"} -o "$TMP/$1.html"
  print_pdf "$TMP/$1.html" "$OUT/$2.pdf" "$3"
}
document MODEL_AND_ASSUMPTIONS model_and_assumptions_overview 25
document POLICY_SCENARIO_COMPARISON policy_scenario_comparison 4
if [ -f "$SRC/slides.html" ]; then print_pdf "$SRC/slides.html" "$OUT/slides.pdf" 30; fi
