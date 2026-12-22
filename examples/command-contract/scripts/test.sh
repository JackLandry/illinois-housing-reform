#!/usr/bin/env sh
# Purpose: placeholder test stage in the optional command-contract example.
# Inputs: replace this example with the project's test suite and test command.
# Outputs: currently prints an instruction and deliberately reports failure.
# Stage: test, after setup; CI must receive a nonzero status when checks fail.
# Run: sh examples/command-contract/scripts/test.sh. Exit: currently 1 by design; set -e propagates future test failures.
# Run the automated tests. CI runs this script if it exists.
# Replace the placeholder below with your real test command. It must exit
# non-zero when tests fail.
set -eu

# Examples (uncomment/replace one):
# pytest
# npm test
# go test ./...

echo "Edit scripts/test.sh with your project's test command."
exit 1
