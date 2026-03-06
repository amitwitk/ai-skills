#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
AI_DIR="$PROJECT_ROOT/_ai"

# --- Helper: resolve {{include:fragments/...}} directives ---
resolve_includes() {
  local input_file="$1"
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ "$line" =~ \{\{include:([^}]+)\}\} ]]; then
      local before="${line%%\{\{include:*}"
      local include_path="${BASH_REMATCH[1]}"
      local after="${line#*\}\}}"
      local include_file="$AI_DIR/$include_path"
      [ -n "$before" ] && printf '%s' "$before"
      if [ -f "$include_file" ]; then
        cat "$include_file"
      else
        echo "WARNING: Include not found: $include_path" >&2
        echo "{{include:$include_path}}"
      fi
      [ -n "$after" ] && printf '%s' "$after"
      echo
    else
      echo "$line"
    fi
  done < "$input_file"
}

# --- Helper: resolve includes then replace {{SKILLS_DIR}} ---
# Supports escaping: \{{ in source becomes literal {{ in output (not processed)
process_file() {
  local input_file="$1"
  local skills_dir="$2"
  # 1. Protect escaped \{{ by replacing with a placeholder
  # 2. Resolve includes and SKILLS_DIR
  # 3. Restore placeholders to literal {{
  sed 's|\\{{|%%ESCAPED_OPEN%%|g' "$input_file" \
    | { tmp=$(mktemp); cat > "$tmp"; resolve_includes "$tmp"; rm -f "$tmp"; } \
    | sed "s|{{SKILLS_DIR}}|$skills_dir|g" \
    | sed 's|%%ESCAPED_OPEN%%|{{|g'
}

HASH_DIR="$AI_DIR/.build-hashes"
mkdir -p "$HASH_DIR"

echo "Building AI tool directories from _ai/ canonical source..."

# --- Load target configs ---
for conf_file in "$AI_DIR/targets"/*.conf; do
  [ -f "$conf_file" ] || continue

  # Reset vars and source config
  TARGET_DIR="" SKILLS_SUBDIR="" WORKFLOW_DIR="" WORKFLOW_FORMAT=""
  source "$conf_file"
  conf_name="$(basename "$conf_file" .conf)"

  # Validate required fields
  for field in TARGET_DIR SKILLS_SUBDIR WORKFLOW_DIR WORKFLOW_FORMAT; do
    if [ -z "${!field}" ]; then
      echo "ERROR: $conf_name.conf is missing required field: $field" >&2
      exit 1
    fi
  done
  if [ "$WORKFLOW_FORMAT" != "toml" ] && [ "$WORKFLOW_FORMAT" != "md" ]; then
    echo "ERROR: $conf_name.conf has unsupported WORKFLOW_FORMAT='$WORKFLOW_FORMAT' (must be 'toml' or 'md')" >&2
    exit 1
  fi

  FULL_TARGET_DIR="$PROJECT_ROOT/$TARGET_DIR"
  SKILLS_DIR="$TARGET_DIR/$SKILLS_SUBDIR"

  # --- Shared skills (only overwrites skills managed by _ai/, leaves others untouched) ---
  if [ -d "$AI_DIR/skills" ]; then
    for skill_dir in "$AI_DIR/skills"/*/; do
      [ -d "$skill_dir" ] || continue
      skill_name="$(basename "$skill_dir")"
      dest="$FULL_TARGET_DIR/$SKILLS_SUBDIR/$skill_name"
      rm -rf "$dest"
      mkdir -p "$dest"

      # Copy scripts as-is
      if [ -d "$skill_dir/scripts" ]; then
        cp -R "$skill_dir/scripts" "$dest/scripts"
        chmod +x "$dest/scripts"/*.sh 2>/dev/null || true
      fi

      # Process non-script files (resolve includes + replace SKILLS_DIR)
      find "$skill_dir" -maxdepth 1 -type f | while read -r file; do
        filename="$(basename "$file")"
        process_file "$file" "$SKILLS_DIR" > "$dest/$filename"
      done

      # Save hash of built SKILL.md for reverse sync comparison
      if [ -f "$dest/SKILL.md" ]; then
        md5 -q "$dest/SKILL.md" > "$HASH_DIR/${conf_name}_${skill_name}.md5"
      fi
    done
  fi

  # --- Workflows ---
  if [ -d "$AI_DIR/workflows" ]; then
    for wf_file in "$AI_DIR/workflows"/*.md; do
      [ -f "$wf_file" ] || continue
      wf_name="$(basename "$wf_file" .md)"

      # Parse frontmatter
      wf_desc=$(awk '/^---$/{c++; next} c==1 && /^description:/{sub(/^description: */, ""); print}' "$wf_file")
      wf_targets=$(awk '/^---$/{c++; next} c==1 && /^targets:/{sub(/^targets: */, ""); print}' "$wf_file")

      # Validate required fields
      if [ -z "$wf_desc" ]; then
        echo "ERROR: $(basename "$wf_file") is missing required 'description:' frontmatter" >&2
        exit 1
      fi
      if [ -z "$wf_targets" ]; then
        echo "ERROR: $(basename "$wf_file") is missing required 'targets:' frontmatter" >&2
        exit 1
      fi

      # Check if this workflow targets the current tool
      if ! echo "$wf_targets" | grep -q "$conf_name"; then
        continue
      fi

      # Extract body (everything after second ---)
      body_start=$(awk '/^---$/{c++; if(c==2){print NR; exit}}' "$wf_file")
      body=$(tail -n +"$((body_start + 1))" "$wf_file")

      # Resolve includes in body
      body_tmp=$(mktemp)
      echo "$body" > "$body_tmp"
      resolved_body=$(process_file "$body_tmp" "$SKILLS_DIR")
      rm -f "$body_tmp"

      dest_dir="$FULL_TARGET_DIR/$WORKFLOW_DIR"
      mkdir -p "$dest_dir"

      if [ "$WORKFLOW_FORMAT" = "toml" ]; then
        dest_file="$dest_dir/$wf_name.toml"
        cat > "$dest_file" <<TOMLEOF
description = "$wf_desc"
prompt = """
$resolved_body
"""
TOMLEOF

      elif [ "$WORKFLOW_FORMAT" = "md" ]; then
        dest_file="$dest_dir/$wf_name.md"
        # Collect extra frontmatter (not description, not targets, not ---)
        extra_fm=$(awk '/^---$/{c++; next} c==1 && !/^description:/ && !/^targets:/{print}' "$wf_file")
        {
          echo "---"
          [ -n "$extra_fm" ] && echo "$extra_fm"
          echo "description: $wf_desc"
          echo "---"
          echo "$resolved_body"
        } > "$dest_file"
      fi

      echo "  $TARGET_DIR/$WORKFLOW_DIR/$wf_name"
    done
  fi

  # --- Generic content (any file with targets: and output: frontmatter) ---
  if [ -d "$AI_DIR/content" ]; then
    for content_file in "$AI_DIR/content"/*.md; do
      [ -f "$content_file" ] || continue

      content_targets=$(awk '/^---$/{c++; next} c==1 && /^targets:/{sub(/^targets: */, ""); print}' "$content_file")
      if ! echo "$content_targets" | grep -q "$conf_name"; then
        continue
      fi

      content_output=$(awk '/^---$/{c++; next} c==1 && /^output:/{sub(/^output: */, ""); print}' "$content_file")
      if [ -z "$content_output" ]; then
        echo "ERROR: $(basename "$content_file") is missing required 'output:' frontmatter" >&2
        exit 1
      fi

      # Extract body (everything after second ---)
      body_start=$(awk '/^---$/{c++; if(c==2){print NR; exit}}' "$content_file")
      body=$(tail -n +"$((body_start + 1))" "$content_file")

      # Resolve includes in body
      body_tmp=$(mktemp)
      echo "$body" > "$body_tmp"
      resolved_body=$(process_file "$body_tmp" "$SKILLS_DIR")
      rm -f "$body_tmp"

      # Collect extra frontmatter (not targets, not output, not ---)
      extra_fm=$(awk '/^---$/{c++; next} c==1 && !/^targets:/ && !/^output:/{print}' "$content_file")

      dest_file="$FULL_TARGET_DIR/$content_output"
      mkdir -p "$(dirname "$dest_file")"
      {
        echo "---"
        [ -n "$extra_fm" ] && echo "$extra_fm"
        echo "---"
        echo "$resolved_body"
      } > "$dest_file"

      echo "  $TARGET_DIR/$content_output"
    done
  fi
done

echo "Done."
