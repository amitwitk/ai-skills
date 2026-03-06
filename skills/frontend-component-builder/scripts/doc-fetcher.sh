#!/bin/bash

# 1. Get the directory where this script resides
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 2. Resolve Project Root Dynamically
PROJECT_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"

if [ -z "$PROJECT_ROOT" ]; then
  echo "ERROR: Could not determine project root."
  exit 1
fi

# 3. Define the Docs Directory
DOCS_DIR="$PROJECT_ROOT/client/.gemini/componentDocs"
COMPONENT_NAME="$1"

if [ -z "$COMPONENT_NAME" ]; then
  echo "Usage: ./doc-fetcher.sh <ComponentName>"
  exit 1
fi

# 4. Find the file (Case-insensitive search)
# We look for [ComponentName].md or [ComponentName].txt inside the docs dir
FOUND_FILE=$(find "$DOCS_DIR" -maxdepth 1 -type f -iname "${COMPONENT_NAME}.md" -o -iname "${COMPONENT_NAME}.txt" | head -n 1)

if [ -f "$FOUND_FILE" ]; then
  cat "$FOUND_FILE"
else
  echo "WARN: No documentation found for '$COMPONENT_NAME' in $DOCS_DIR"
  echo "Proceeding with standard usage assumptions."
fi
