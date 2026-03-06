#!/bin/bash
# Detects skills edited directly in tool directories (e.g., .gemini/skills/, .windsurf/skills/)
# and syncs them back to _ai/skills/ (reversing the path substitution).
# Uses build hashes to detect real edits (ignores differences from escape resolution).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
AI_DIR="$PROJECT_ROOT/_ai"
HASH_DIR="$AI_DIR/.build-hashes"

SYNCED=false

for skill_dir in "$AI_DIR/skills"/*/; do
  [ -d "$skill_dir" ] || continue
  skill_name="$(basename "$skill_dir")"
  ai_skill="$AI_DIR/skills/$skill_name/SKILL.md"

  if [ ! -f "$ai_skill" ]; then continue; fi

  # Check each target
  for conf_file in "$AI_DIR/targets"/*.conf; do
    [ -f "$conf_file" ] || continue
    TARGET_DIR="" SKILLS_SUBDIR=""
    source "$conf_file"
    conf_name="$(basename "$conf_file" .conf)"

    SKILLS_DIR="$TARGET_DIR/$SKILLS_SUBDIR"
    tool_skill="$PROJECT_ROOT/$TARGET_DIR/$SKILLS_SUBDIR/$skill_name/SKILL.md"
    if [ ! -f "$tool_skill" ]; then continue; fi

    # Compare current file hash against what the build produced
    hash_file="$HASH_DIR/${conf_name}_${skill_name}.md5"
    if [ -f "$hash_file" ]; then
      build_hash=$(cat "$hash_file")
      current_hash=$(md5 -q "$tool_skill")
      if [ "$build_hash" = "$current_hash" ]; then
        # File unchanged since build — no external edit
        continue
      fi
    fi

    # File was edited externally — reverse the SKILLS_DIR substitution and sync back
    reversed=$(sed "s|$SKILLS_DIR|{{SKILLS_DIR}}|g" "$tool_skill")

    echo "[reverse-sync] $SKILLS_DIR/$skill_name/SKILL.md was edited externally, syncing to _ai/"
    echo "$reversed" > "$ai_skill"
    SYNCED=true

    # Also sync scripts back if they changed
    if [ -d "$PROJECT_ROOT/$TARGET_DIR/$SKILLS_SUBDIR/$skill_name/scripts" ]; then
      mkdir -p "$AI_DIR/skills/$skill_name/scripts"
      cp -R "$PROJECT_ROOT/$TARGET_DIR/$SKILLS_SUBDIR/$skill_name/scripts/"* "$AI_DIR/skills/$skill_name/scripts/" 2>/dev/null || true
    fi

    break  # First edit wins — don't check other targets for this skill
  done
done

if [ "$SYNCED" = true ]; then
  echo "[reverse-sync] Done. Forward build will follow."
else
  echo "[reverse-sync] No external edits detected."
fi
