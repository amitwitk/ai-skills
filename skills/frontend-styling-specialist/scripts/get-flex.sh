#!/bin/bash

# 1. Get the directory where this script resides (Robust method)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 2. Resolve Project Root Dynamically
# We ask git to tell us the root directory of the repository.
# This works regardless of where this script is located inside the repo.
PROJECT_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"

# Safety check: Ensure we actually found a root
if [ -z "$PROJECT_ROOT" ]; then
  echo "ERROR: Could not determine project root. Are you inside a Git repository?"
  exit 1
fi

# 3. Define the target file path RELATIVE to the Project Root
# This path never changes, even if the script moves.
TARGET_FILE="$PROJECT_ROOT/fabric-ui/packages/theme/src/context/FabricThemeProvider.tsx"

# 4. Check if file exists (debug helper)
if [ ! -f "$TARGET_FILE" ]; then
  echo "ERROR: Could not find file at: $TARGET_FILE"
  echo "Verified Project Root as: $PROJECT_ROOT"
  exit 1
fi

# 5. Run the perl command
perl -0777 -ne 'print $1 if /(?:export\s+)?const\s+flex\s*=\s*(\{ (?: [^{}]* | (?1) )* \})/xg' "$TARGET_FILE"
