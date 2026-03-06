#!/bin/bash

# 1. Get the directory where this script resides
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 2. Resolve Project Root Dynamically
PROJECT_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"

if [ -z "$PROJECT_ROOT" ]; then
  echo "ERROR: Could not determine project root."
  exit 1
fi

# 3. Check for input argument (Test File Path)
TEST_FILE="$1"

if [ -z "$TEST_FILE" ]; then
  echo "Usage: ./run-test.sh <PathToTestFile>"
  exit 1
fi

echo "Running test for: $TEST_FILE"

# 4. Execute the test command in non-interactive mode
(
  cd "$PROJECT_ROOT/client" || exit 1
  # Remove 'client/' prefix if present
  RELATIVE_TEST_PATH="${TEST_FILE#client/}"

  # CI=true forces most test runners (Jest/Vitest) to run once and exit.
  # We also add '--run' which is specific to Vitest to force a single run.
  # If you use Jest, it ignores '--run' but respects CI=true.
  CI=true npm run test -- "$RELATIVE_TEST_PATH" --run
)
