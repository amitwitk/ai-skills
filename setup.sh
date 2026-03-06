#!/bin/bash
# One-time setup for the _ai/ build system in a project.
# Run from the project root: sh ~/ai-skills/setup.sh
#
# What it does:
#   1. Creates a symlink: ./_ai → this repo
#   2. Adds _ai to .git/info/exclude (local-only, not committed)
#   3. Installs brew dependencies (fswatch, terminal-notifier)
#   4. Installs and loads the launchd file watcher
#   5. Runs the initial validation (lint + build + tests)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

# --- Detect project root (must be run from a git repo) ---
if ! git rev-parse --show-toplevel >/dev/null 2>&1; then
  echo "ERROR: Run this script from inside a git project."
  echo "Usage: cd ~/IdeaProjects/my-project && sh $REPO_DIR/setup.sh"
  exit 1
fi

PROJECT_ROOT="$(git rev-parse --show-toplevel)"
PROJECT_NAME="$(basename "$PROJECT_ROOT")"

echo "Setting up _ai/ in: $PROJECT_ROOT"
echo "Linking to: $REPO_DIR"
echo ""

# --- Step 1: Create symlink ---
if [ -L "$PROJECT_ROOT/_ai" ]; then
  existing_target="$(readlink "$PROJECT_ROOT/_ai")"
  if [ "$existing_target" = "$REPO_DIR" ]; then
    echo "✓ Symlink already exists: _ai → $REPO_DIR"
  else
    echo "ERROR: _ai symlink exists but points to $existing_target (expected $REPO_DIR)"
    echo "Remove it first: rm $PROJECT_ROOT/_ai"
    exit 1
  fi
elif [ -d "$PROJECT_ROOT/_ai" ]; then
  echo "ERROR: _ai/ is a real directory, not a symlink."
  echo "If migrating from an embedded _ai/, back it up first:"
  echo "  mv $PROJECT_ROOT/_ai $PROJECT_ROOT/_ai.bak"
  exit 1
else
  ln -s "$REPO_DIR" "$PROJECT_ROOT/_ai"
  echo "✓ Created symlink: _ai → $REPO_DIR"
fi

# --- Step 2: Add to git exclude ---
EXCLUDE_FILE="$PROJECT_ROOT/.git/info/exclude"
mkdir -p "$(dirname "$EXCLUDE_FILE")"
if grep -qx '_ai' "$EXCLUDE_FILE" 2>/dev/null || grep -qx '_ai/' "$EXCLUDE_FILE" 2>/dev/null; then
  echo "✓ _ai already in .git/info/exclude"
else
  echo '_ai' >> "$EXCLUDE_FILE"
  echo "✓ Added _ai to .git/info/exclude"
fi

# --- Step 3: Install dependencies ---
echo ""
echo "Checking dependencies..."
missing=()
command -v fswatch >/dev/null 2>&1 || missing+=(fswatch)
command -v terminal-notifier >/dev/null 2>&1 || missing+=(terminal-notifier)

if [ ${#missing[@]} -gt 0 ]; then
  if command -v brew >/dev/null 2>&1; then
    echo "Installing: ${missing[*]}"
    brew install "${missing[@]}"
  else
    echo "ERROR: Homebrew not found. Install these manually: ${missing[*]}"
    exit 1
  fi
else
  echo "✓ All dependencies installed (fswatch, terminal-notifier)"
fi

# --- Step 4: Install launchd watcher ---
echo ""
PLIST_NAME="com.ai-skills-watcher.$(echo "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]')"
PLIST_DIR="$HOME/Library/LaunchAgents"
PLIST_FILE="$PLIST_DIR/$PLIST_NAME.plist"

# Unload existing if present
launchctl unload "$PLIST_FILE" 2>/dev/null || true

mkdir -p "$PLIST_DIR"
cat > "$PLIST_FILE" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$PLIST_NAME</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$PROJECT_ROOT/_ai/watch.sh</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>ProcessType</key>
    <string>Interactive</string>
    <key>StandardOutPath</key>
    <string>/tmp/$PLIST_NAME.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/$PLIST_NAME.log</string>
</dict>
</plist>
PLIST

launchctl load "$PLIST_FILE"
echo "✓ Installed and loaded watcher: $PLIST_NAME"
echo "  Log: /tmp/$PLIST_NAME.log"

# --- Step 5: Initial validation ---
echo ""
echo "Running initial validation..."
echo ""
sh "$PROJECT_ROOT/_ai/validate.sh"

echo ""
echo "=============================="
echo "  Setup complete!"
echo "=============================="
echo ""
echo "The watcher is running. Any changes to _ai/ will"
echo "auto-build to .gemini/ and .windsurf/."
echo ""
echo "Useful commands:"
echo "  sh _ai/validate.sh              # Run lint + build + tests"
echo "  cat /tmp/$PLIST_NAME.log        # View watcher logs"
echo "  launchctl list | grep ai-skills # Check watcher status"
