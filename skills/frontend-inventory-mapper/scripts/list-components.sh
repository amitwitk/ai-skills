#!/bin/bash

# Get the directory where this script resides
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Resolve Project Root Dynamically
PROJECT_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"

if [ -z "$PROJECT_ROOT" ]; then
  echo "ERROR: Could not determine project root."
  exit 1
fi

# --- Config ---
FABRIC_DIR="$PROJECT_ROOT/fabric-ui/packages/components"
CLIENT_DIR="$PROJECT_ROOT/client/src/components"
CLIENT_ALIAS="@components"

echo "Scanning for components..."
echo "Format: [Filename] => [Import Statement]"
echo "----------------------------------------"

# Function to check if a file should be ignored
should_ignore() {
    local filename=$1
    local stem="${filename%.tsx}"

    # 1. Skip index files
    if [ "$stem" == "index" ]; then return 0; fi

    # 2. Skip if name contains a dot (e.g., Button.test, Button.styles)
    if [[ "$stem" == *"."* ]]; then return 0; fi

    # 3. Skip specific keywords (types, utils, hooks, constants)
    # Convert to lowercase for case-insensitive matching
    local lower_stem=$(echo "$stem" | tr '[:upper:]' '[:lower:]')

    if [[ "$lower_stem" == *"types"* ]] || \
       [[ "$lower_stem" == *"utils"* ]] || \
       [[ "$lower_stem" == *"hooks"* ]] || \
       [[ "$lower_stem" == *"constants"* ]]; then
       return 0
    fi

    return 1 # Do not ignore
}

# 1. Process Fabric UI Components
if [ -d "$FABRIC_DIR" ]; then
    find "$FABRIC_DIR" -maxdepth 3 -name '*.tsx' -not -path '*/.*' | sort | while read -r filepath; do
        filename=$(basename "$filepath")
        stem="${filename%.tsx}"

        # Check filter
        if should_ignore "$filename"; then continue; fi

        echo "${filename} => import { $stem } from '@fabric-ui/components';"
    done
fi

# 2. Process Client Components
if [ -d "$CLIENT_DIR" ]; then
    find "$CLIENT_DIR" -maxdepth 3 -name '*.tsx' -not -path '*/.*' | sort | while read -r filepath; do
        filename=$(basename "$filepath")
        stem="${filename%.tsx}"

        # Check filter
        if should_ignore "$filename"; then continue; fi

        # Calculate import path
        relative_path="${filepath#$CLIENT_DIR/}"
        import_path="${relative_path%.tsx}"

        echo "${filename} => import $stem from '$CLIENT_ALIAS/$import_path';"
    done
fi
