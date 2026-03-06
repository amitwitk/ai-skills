#!/bin/bash
# Validates the _ai/ directory: runs linter, then build.
# Use after any change to _ai/ content.
# Run: sh _ai/validate.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Running linter ==="
if ! bash "$SCRIPT_DIR/lint.sh"; then
  echo ""
  echo "VALIDATION FAILED: Fix lint errors above before proceeding."
  exit 1
fi

echo ""
echo "=== Running build ==="
if ! sh "$SCRIPT_DIR/build.sh"; then
  echo ""
  echo "VALIDATION FAILED: Fix build errors above before proceeding."
  exit 1
fi

echo ""
echo "=== Running tests ==="
if ! sh "$SCRIPT_DIR/test.sh"; then
  echo ""
  echo "VALIDATION FAILED: Fix test failures above before proceeding."
  exit 1
fi

echo ""
echo "=============================="
echo "  All validations passed!"
echo "=============================="
