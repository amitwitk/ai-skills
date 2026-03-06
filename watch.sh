#!/bin/bash
# Bidirectional watcher for AI skill sync.
# Watches _ai/ and all target skill directories (loaded from _ai/targets/*.conf).
# Managed by launchd — should not need to be run manually.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
LOCK_FILE="/tmp/ai-skills-sync.lock"
STATUS_FILE="/tmp/ai-skills-build.status"
LAST_STATUS_FILE="/tmp/ai-skills-build.last-status"

cleanup() { rm -f "$LOCK_FILE"; }
trap cleanup EXIT

# Only notify if status changed from last time
notify_if_changed() {
  local title="$1" message="$2" sound="$3"
  local new_status="$title: $message"
  local old_status=""
  [ -f "$LAST_STATUS_FILE" ] && old_status=$(cat "$LAST_STATUS_FILE")
  if [ "$new_status" != "$old_status" ]; then
    /opt/homebrew/bin/terminal-notifier -title "$title" -message "$message" -sound "$sound" 2>/dev/null || true
  fi
  echo "$new_status" > "$LAST_STATUS_FILE"
}

# Run build and notify on failure
run_build() {
  local build_output
  # Run linter first — if it fails, skip the build
  local lint_output
  if ! lint_output=$(bash "$SCRIPT_DIR/lint.sh" 2>&1); then
    echo "$lint_output"
    local error_count first_error
    error_count=$(echo "$lint_output" | grep -c 'ERROR:' || true)
    first_error=$(echo "$lint_output" | grep 'ERROR:' | head -1 | sed 's/^ *ERROR: //')
    local msg="$first_error"
    [ "$error_count" -gt 1 ] && msg="$first_error (+$((error_count - 1)) more)"
    echo "FAILED: $msg" > "$STATUS_FILE"
    notify_if_changed "AI Lint Failed" "$msg" "Basso"
    return 1
  fi
  if build_output=$(sh "$SCRIPT_DIR/build.sh" 2>&1); then
    echo "$build_output"
    echo "ok" > "$STATUS_FILE"
    notify_if_changed "AI Build Passed" "All skills and workflows built successfully" "Glass"
  else
    echo "$build_output"
    local build_error
    build_error=$(echo "$build_output" | grep 'ERROR:' | head -1 | sed 's/^ *ERROR: //')
    echo "FAILED: $build_error" > "$STATUS_FILE"
    notify_if_changed "AI Build Failed" "$build_error" "Basso"
  fi
}

run_reverse_sync() {
  local sync_output
  if sync_output=$(sh "$SCRIPT_DIR/reverse-sync.sh" 2>&1); then
    echo "$sync_output"
  else
    echo "$sync_output"
    echo "FAILED: reverse-sync error" > "$STATUS_FILE"
    notify_if_changed "AI Build Failed" "reverse-sync.sh failed" "Basso"
    return 1
  fi
}

# Build watch list: _ai/ source dirs + each target's skills dir
WATCH_DIRS=(
  "$SCRIPT_DIR/skills"
  "$SCRIPT_DIR/workflows"
  "$SCRIPT_DIR/fragments"
  "$SCRIPT_DIR/content"
  "$SCRIPT_DIR/targets"
)

# Add each target's skills directory
for conf_file in "$SCRIPT_DIR/targets"/*.conf; do
  [ -f "$conf_file" ] || continue
  TARGET_DIR="" SKILLS_SUBDIR=""
  source "$conf_file"
  target_skills="$PROJECT_ROOT/$TARGET_DIR/$SKILLS_SUBDIR"
  [ -d "$target_skills" ] && WATCH_DIRS+=("$target_skills")
done

/opt/homebrew/bin/fswatch -r -l 2 --exclude '\.DS_Store' "${WATCH_DIRS[@]}" | while read -r changed_path; do

  # Skip if already processing (prevents loops)
  if [ -f "$LOCK_FILE" ]; then continue; fi
  touch "$LOCK_FILE"

  case "$changed_path" in
    "$SCRIPT_DIR/"*)
      echo "[ai-watch] _ai/ changed → forward build"
      run_build
      ;;
    *)
      # Must be a target skills dir — reverse sync + forward build
      echo "[ai-watch] Tool dir changed → reverse sync + forward build"
      run_reverse_sync && run_build
      ;;
  esac

  # Keep lock for 3s to drain queued fswatch events from the build's own output
  sleep 3
  rm -f "$LOCK_FILE"
done
