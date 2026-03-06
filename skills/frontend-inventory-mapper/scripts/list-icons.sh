#!/bin/bash

# Get the directory where this script resides
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Resolve Project Root Dynamically
PROJECT_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"

if [ -z "$PROJECT_ROOT" ]; then
  echo "ERROR: Could not determine project root."
  exit 1
fi

# Define the root directory for icons
SEARCH_DIR="$PROJECT_ROOT/fabric-ui/packages/icons/assets/svg"
# Define the base import string
BASE_IMPORT="@fabric-ui/icons"

# Check if directory exists to avoid errors
if [ ! -d "$SEARCH_DIR" ]; then
  echo "Error: Directory $SEARCH_DIR not found."
  exit 1
fi

echo "Scanning for icons in: $SEARCH_DIR"
echo "Format: [Filename] => [Import Path]"
echo "-------------------------------------"

# Find all .svg files
find "$SEARCH_DIR" -name '*.svg' | sort | while read -r filepath; do

  # 1. Get the actual filename (e.g., 'CRITICAL.svg')
  filename=$(basename "$filepath")

  # 2. Get the path relative to the search directory
  # This removes the 'fabric-ui/.../svg/' prefix
  relative_path="${filepath#$SEARCH_DIR/}"

  # 3. Get the directory name of that relative path
  # If file is 'Aging.svg', dirname is '.'
  # If file is 'colorful/CRITICAL.svg', dirname is 'colorful'
  sub_dir=$(dirname "$relative_path")

  # 4. Construct the import path
  if [ "$sub_dir" == "." ]; then
    final_import="$BASE_IMPORT"
  else
    final_import="$BASE_IMPORT/$sub_dir"
  fi

  # Output the result
  echo "$filename => $final_import"
done
