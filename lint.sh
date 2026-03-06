#!/bin/bash
# Linter for the _ai/ directory.
# Validates all skills, workflows, content, and fragments before the build runs.
# Run: bash _ai/lint.sh   (requires bash for process substitution)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
AI_DIR="$PROJECT_ROOT/_ai"

ERRORS=0
WARNINGS=0

error() { ERRORS=$((ERRORS + 1)); echo "  ERROR: $1"; }
warn()  { WARNINGS=$((WARNINGS + 1)); echo "  WARN:  $1"; }
ok()    { echo "  OK:    $1"; }

# Helper: find the closing --- line number (end of frontmatter)
fm_end_line() {
  local file="$1"
  awk '/^---$/{c++; if(c==2){print NR; exit}}' "$file"
}

# --- Collect valid target names from configs ---
VALID_TARGETS=()
for conf_file in "$AI_DIR/targets"/*.conf; do
  [ -f "$conf_file" ] || continue
  VALID_TARGETS+=("$(basename "$conf_file" .conf)")
done

if [ ${#VALID_TARGETS[@]} -eq 0 ]; then
  error "No target configs found in _ai/targets/"
fi

# Helper: extract a frontmatter field value
fm_field() {
  local file="$1" field="$2"
  awk '/^---$/{c++; next} c==1 && /^'"$field"':/{sub(/^'"$field"': */, ""); print}' "$file"
}

# Helper: find the line number of a frontmatter field
fm_line() {
  local file="$1" field="$2"
  local line_num
  line_num=$(awk '/^---$/{c++; next} c==1 && /^'"$field"':/{print NR; exit}' "$file")
  echo "${line_num:-1}"
}

# Helper: check include references and report with line numbers
check_includes() {
  local file="$1" label="$2"
  local inc_matches
  inc_matches=$(sed 's|\\{{[^}]*}}||g' "$file" | grep -n '{{include:' 2>/dev/null || true)
  if [ -n "$inc_matches" ]; then
    # Use process substitution to avoid subshell (keeps ERRORS counter in scope)
    while IFS= read -r match_line; do
      [ -z "$match_line" ] && continue
      local line_num="${match_line%%:*}"
      local inc_path
      inc_path=$(echo "$match_line" | grep -oE '\{\{include:([^}]+)\}\}' | sed 's/{{include://;s/}}//')
      if [ -n "$inc_path" ] && [ ! -f "$AI_DIR/$inc_path" ]; then
        error "$label:$line_num include references missing file: $inc_path"
      fi
    done <<< "$inc_matches"
  fi
}

# Helper: check if targets array contains only valid target names
validate_targets() {
  local file="$1" targets_str="$2"
  local line_num
  line_num=$(fm_line "$file" "targets")
  # Strip brackets and split by comma
  local cleaned
  cleaned=$(echo "$targets_str" | tr -d '[]' | tr ',' '\n' | sed 's/^ *//;s/ *$//')
  while IFS= read -r target; do
    [ -z "$target" ] && continue
    local found=false
    for valid in "${VALID_TARGETS[@]}"; do
      if [ "$target" = "$valid" ]; then
        found=true
        break
      fi
    done
    if [ "$found" = false ]; then
      error "$(basename "$file"):$line_num unknown target '$target' (valid: ${VALID_TARGETS[*]})"
    fi
  done <<< "$cleaned"
}

# -------------------------------------------------------
echo "=== Linting skills ==="
if [ -d "$AI_DIR/skills" ]; then
  for skill_dir in "$AI_DIR/skills"/*/; do
    [ -d "$skill_dir" ] || continue
    skill_name="$(basename "$skill_dir")"
    skill_file="$skill_dir/SKILL.md"
    skill_label="skills/$skill_name/SKILL.md"

    if [ ! -f "$skill_file" ]; then
      error "skills/$skill_name/ is missing SKILL.md"
      continue
    fi

    # Check frontmatter exists
    if ! head -1 "$skill_file" | grep -q '^---$'; then
      error "$skill_label:1 missing frontmatter (must start with ---)"
      continue
    fi

    # Check required fields
    name_val=$(fm_field "$skill_file" "name")
    desc_val=$(fm_field "$skill_file" "description")
    if [ -z "$name_val" ]; then
      error "$skill_label:$(fm_end_line "$skill_file") missing 'name:' in frontmatter"
    fi
    if [ -z "$desc_val" ]; then
      error "$skill_label:$(fm_end_line "$skill_file") missing 'description:' in frontmatter"
    fi

    # Check for hardcoded target paths (should use {{SKILLS_DIR}} or \{{SKILLS_DIR}})
    for valid in "${VALID_TARGETS[@]}"; do
      TARGET_DIR=""
      source "$AI_DIR/targets/${valid}.conf"
      local_match=$(sed 's|\\{{||g' "$skill_file" | grep -nE "(^|[^a-zA-Z])sh +['\"]?\.?$TARGET_DIR/" | head -1 || true)
      if [ -n "$local_match" ]; then
        local_line="${local_match%%:*}"
        warn "$skill_label:$local_line may have hardcoded path to $TARGET_DIR/ (use \{{SKILLS_DIR}} instead)"
      fi
    done

    # Check include references
    check_includes "$skill_file" "$skill_label"

    ok "skills/$skill_name"
  done
else
  echo "  SKIP: No skills/ directory"
fi

# -------------------------------------------------------
echo ""
echo "=== Linting workflows ==="
if [ -d "$AI_DIR/workflows" ]; then
  for wf_file in "$AI_DIR/workflows"/*.md; do
    [ -f "$wf_file" ] || continue
    wf_name="$(basename "$wf_file")"
    wf_label="workflows/$wf_name"

    # Check frontmatter exists
    if ! head -1 "$wf_file" | grep -q '^---$'; then
      error "$wf_label:1 missing frontmatter (must start with ---)"
      continue
    fi

    # Check second --- delimiter exists
    delim_count=$(grep -c '^---$' "$wf_file" || true)
    if [ "$delim_count" -lt 2 ]; then
      error "$wf_label:1 frontmatter not closed (needs two --- lines)"
      continue
    fi

    # Check required fields
    desc_val=$(fm_field "$wf_file" "description")
    targets_val=$(fm_field "$wf_file" "targets")
    if [ -z "$desc_val" ]; then
      error "$wf_label:$(fm_end_line "$wf_file") missing 'description:' in frontmatter"
    fi
    if [ -z "$targets_val" ]; then
      error "$wf_label:$(fm_end_line "$wf_file") missing 'targets:' in frontmatter"
    else
      validate_targets "$wf_file" "$targets_val"
    fi

    # Check include references
    check_includes "$wf_file" "$wf_label"

    ok "workflows/$wf_name"
  done
else
  echo "  SKIP: No workflows/ directory"
fi

# -------------------------------------------------------
echo ""
echo "=== Linting content ==="
if [ -d "$AI_DIR/content" ]; then
  for content_file in "$AI_DIR/content"/*.md; do
    [ -f "$content_file" ] || continue
    content_name="$(basename "$content_file")"
    content_label="content/$content_name"

    # Check frontmatter exists
    if ! head -1 "$content_file" | grep -q '^---$'; then
      error "$content_label:1 missing frontmatter (must start with ---)"
      continue
    fi

    # Check second --- delimiter
    delim_count=$(grep -c '^---$' "$content_file" || true)
    if [ "$delim_count" -lt 2 ]; then
      error "$content_label:1 frontmatter not closed (needs two --- lines)"
      continue
    fi

    # Check required fields
    targets_val=$(fm_field "$content_file" "targets")
    output_val=$(fm_field "$content_file" "output")
    if [ -z "$targets_val" ]; then
      error "$content_label:$(fm_end_line "$content_file") missing 'targets:' in frontmatter"
    else
      validate_targets "$content_file" "$targets_val"
    fi
    if [ -z "$output_val" ]; then
      error "$content_label:$(fm_end_line "$content_file") missing 'output:' in frontmatter"
    fi

    # Check include references
    check_includes "$content_file" "$content_label"

    ok "content/$content_name"
  done
else
  echo "  SKIP: No content/ directory"
fi

# -------------------------------------------------------
echo ""
echo "=== Linting fragments ==="
if [ -d "$AI_DIR/fragments" ]; then
  for frag_file in "$AI_DIR/fragments"/*.md; do
    [ -f "$frag_file" ] || continue
    frag_name="$(basename "$frag_file")"
    frag_label="fragments/$frag_name"

    # Fragments should NOT have frontmatter
    if head -1 "$frag_file" | grep -q '^---$'; then
      error "$frag_label:1 fragments should NOT have frontmatter (remove --- blocks)"
    fi

    # Fragments should NOT use include directives (no nesting) — skip escaped \{{
    local_match=$(sed 's|\\{{[^}]*}}||g' "$frag_file" | grep -n '{{include:' 2>/dev/null | head -1 || true)
    if [ -n "$local_match" ]; then
      local_line="${local_match%%:*}"
      error "$frag_label:$local_line fragments cannot include other fragments (nested includes not supported)"
    fi

    ok "fragments/$frag_name"
  done
else
  echo "  SKIP: No fragments/ directory"
fi

# -------------------------------------------------------
echo ""
echo "=== Linting target configs ==="
for conf_file in "$AI_DIR/targets"/*.conf; do
  [ -f "$conf_file" ] || continue
  conf_name="$(basename "$conf_file")"

  TARGET_DIR="" SKILLS_SUBDIR="" WORKFLOW_DIR="" WORKFLOW_FORMAT=""
  source "$conf_file"

  for field in TARGET_DIR SKILLS_SUBDIR WORKFLOW_DIR WORKFLOW_FORMAT; do
    if [ -z "${!field}" ]; then
      local_line=$(grep -n "^$field=" "$conf_file" | head -1 | cut -d: -f1)
      error "targets/$conf_name:${local_line:-1} missing required field $field"
    fi
  done

  if [ -n "$WORKFLOW_FORMAT" ] && [ "$WORKFLOW_FORMAT" != "toml" ] && [ "$WORKFLOW_FORMAT" != "md" ]; then
    local_line=$(grep -n '^WORKFLOW_FORMAT=' "$conf_file" | head -1 | cut -d: -f1)
    error "targets/$conf_name:${local_line:-1} WORKFLOW_FORMAT='$WORKFLOW_FORMAT' (must be 'toml' or 'md')"
  fi

  ok "targets/$conf_name"
done

# --- Summary ---
echo ""
echo "=============================="
if [ $ERRORS -gt 0 ]; then
  echo "  $ERRORS error(s), $WARNINGS warning(s)"
  echo "=============================="
  exit 1
elif [ $WARNINGS -gt 0 ]; then
  echo "  0 errors, $WARNINGS warning(s)"
  echo "=============================="
  exit 0
else
  echo "  All clean!"
  echo "=============================="
  exit 0
fi
