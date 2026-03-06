#!/bin/bash
# Tests for the _ai/ build infrastructure.
# Run: sh _ai/test.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
AI_DIR="$PROJECT_ROOT/_ai"

PASSED=0
FAILED=0
ERRORS=""

pass() { PASSED=$((PASSED + 1)); echo "  PASS: $1"; }
fail() { FAILED=$((FAILED + 1)); ERRORS="$ERRORS\n  FAIL: $1"; echo "  FAIL: $1"; }

# --- Setup: create isolated temp workspace with git repo ---
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

git -C "$TEMP_DIR" init -q

# Copy _ai/ to temp
cp -R "$AI_DIR" "$TEMP_DIR/_ai"

# Create target directories
mkdir -p "$TEMP_DIR/.gemini/skills" "$TEMP_DIR/.windsurf/skills"
mkdir -p "$TEMP_DIR/.gemini/commands" "$TEMP_DIR/.windsurf/workflows"

# Add an "upstream-only" skill that should survive the build
mkdir -p "$TEMP_DIR/.gemini/skills/upstream-only-skill"
echo "I am upstream" > "$TEMP_DIR/.gemini/skills/upstream-only-skill/SKILL.md"

echo "=== Running build ==="
sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1
echo ""

# -------------------------------------------------------
echo "=== Test: Forward build ==="
for target in .gemini .windsurf; do
  for skill_dir in "$TEMP_DIR/_ai/skills"/*/; do
    skill_name="$(basename "$skill_dir")"
    if [ -f "$TEMP_DIR/$target/skills/$skill_name/SKILL.md" ]; then
      pass "$target/skills/$skill_name exists"
    else
      fail "$target/skills/$skill_name missing"
    fi
  done
done

# -------------------------------------------------------
echo ""
echo "=== Test: SKILLS_DIR replacement ==="
for skill_dir in "$TEMP_DIR/_ai/skills"/*/; do
  skill_name="$(basename "$skill_dir")"
  # Only test skills with unescaped {{SKILLS_DIR}} (skip skills that only have \{{ escapes)
  has_unescaped=$(sed 's|\\{{||g' "$TEMP_DIR/_ai/skills/$skill_name/SKILL.md" 2>/dev/null | grep -c '{{SKILLS_DIR}}' || true)
  if [ "$has_unescaped" -gt 0 ]; then
    if grep -q '{{SKILLS_DIR}}' "$TEMP_DIR/.gemini/skills/$skill_name/SKILL.md" 2>/dev/null; then
      fail ".gemini/$skill_name has unresolved {{SKILLS_DIR}}"
    else
      pass ".gemini/$skill_name: SKILLS_DIR resolved"
    fi
    if grep -q '{{SKILLS_DIR}}' "$TEMP_DIR/.windsurf/skills/$skill_name/SKILL.md" 2>/dev/null; then
      fail ".windsurf/$skill_name has unresolved {{SKILLS_DIR}}"
    else
      pass ".windsurf/$skill_name: SKILLS_DIR resolved"
    fi
    if grep -q '.gemini/skills' "$TEMP_DIR/.gemini/skills/$skill_name/SKILL.md" 2>/dev/null; then
      pass ".gemini/$skill_name: paths point to .gemini/skills"
    else
      fail ".gemini/$skill_name: paths don't point to .gemini/skills"
    fi
    if grep -q '.windsurf/skills' "$TEMP_DIR/.windsurf/skills/$skill_name/SKILL.md" 2>/dev/null; then
      pass ".windsurf/$skill_name: paths point to .windsurf/skills"
    else
      fail ".windsurf/$skill_name: paths don't point to .windsurf/skills"
    fi
  fi
done

# -------------------------------------------------------
echo ""
echo "=== Test: Include resolution ==="
mkdir -p "$TEMP_DIR/_ai/skills/test-include"
mkdir -p "$TEMP_DIR/_ai/fragments"
echo "This is shared content." > "$TEMP_DIR/_ai/fragments/test-frag.md"
cat > "$TEMP_DIR/_ai/skills/test-include/SKILL.md" <<'EOF'
# Test Skill
{{include:fragments/test-frag.md}}
Done.
EOF

sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1

if grep -q "This is shared content." "$TEMP_DIR/.gemini/skills/test-include/SKILL.md" 2>/dev/null; then
  pass "Include resolved in .gemini"
else
  fail "Include NOT resolved in .gemini"
fi
if grep -q '{{include:' "$TEMP_DIR/.gemini/skills/test-include/SKILL.md" 2>/dev/null; then
  fail "Unresolved include directive in .gemini"
else
  pass "No leftover include directives in .gemini"
fi

# -------------------------------------------------------
echo ""
echo "=== Test: Workflow generation ==="
mkdir -p "$TEMP_DIR/_ai/workflows"
cat > "$TEMP_DIR/_ai/workflows/test-wf.md" <<'EOF'
---
description: Test workflow
targets: [gemini, windsurf]
---

Do the thing at {{SKILLS_DIR}}/someskill.
EOF

sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1

# Gemini: TOML
if [ -f "$TEMP_DIR/.gemini/commands/test-wf.toml" ]; then
  pass "Gemini workflow is TOML"
  if grep -q '^description = "Test workflow"' "$TEMP_DIR/.gemini/commands/test-wf.toml"; then
    pass "Gemini TOML has description"
  else
    fail "Gemini TOML missing description"
  fi
  if grep -q '^prompt = """' "$TEMP_DIR/.gemini/commands/test-wf.toml"; then
    pass "Gemini TOML has prompt block"
  else
    fail "Gemini TOML missing prompt block"
  fi
  if grep -q '.gemini/skills/someskill' "$TEMP_DIR/.gemini/commands/test-wf.toml"; then
    pass "Gemini TOML: SKILLS_DIR resolved"
  else
    fail "Gemini TOML: SKILLS_DIR not resolved"
  fi
else
  fail "Gemini workflow TOML not created"
fi

# Windsurf: MD
if [ -f "$TEMP_DIR/.windsurf/workflows/test-wf.md" ]; then
  pass "Windsurf workflow is MD"
  if grep -q '^description: Test workflow' "$TEMP_DIR/.windsurf/workflows/test-wf.md"; then
    pass "Windsurf MD has description"
  else
    fail "Windsurf MD missing description"
  fi
  if grep -q '.windsurf/skills/someskill' "$TEMP_DIR/.windsurf/workflows/test-wf.md"; then
    pass "Windsurf MD: SKILLS_DIR resolved"
  else
    fail "Windsurf MD: SKILLS_DIR not resolved"
  fi
else
  fail "Windsurf workflow MD not created"
fi

# -------------------------------------------------------
echo ""
echo "=== Test: Extra frontmatter preserved ==="
cat > "$TEMP_DIR/_ai/workflows/test-extra-fm.md" <<'EOF'
---
description: Extra FM test
targets: [windsurf]
auto_execution_mode: 0
---

Body here.
EOF

sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1

if [ -f "$TEMP_DIR/.windsurf/workflows/test-extra-fm.md" ]; then
  if grep -q 'auto_execution_mode: 0' "$TEMP_DIR/.windsurf/workflows/test-extra-fm.md"; then
    pass "Extra frontmatter preserved in windsurf MD"
  else
    fail "Extra frontmatter lost in windsurf MD"
  fi
else
  fail "Extra FM workflow not created"
fi

# -------------------------------------------------------
echo ""
echo "=== Test: Single-target workflow ==="
cat > "$TEMP_DIR/_ai/workflows/test-gemini-only.md" <<'EOF'
---
description: Gemini only
targets: [gemini]
---

Only for gemini.
EOF

sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1

if [ -f "$TEMP_DIR/.gemini/commands/test-gemini-only.toml" ]; then
  pass "Gemini-only workflow created for gemini"
else
  fail "Gemini-only workflow NOT created for gemini"
fi
if [ -f "$TEMP_DIR/.windsurf/workflows/test-gemini-only.md" ]; then
  fail "Gemini-only workflow incorrectly created for windsurf"
else
  pass "Gemini-only workflow correctly skipped for windsurf"
fi

# -------------------------------------------------------
echo ""
echo "=== Test: Reverse sync ==="
sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1

EDIT_SKILL="test-include"
if [ -f "$TEMP_DIR/.gemini/skills/$EDIT_SKILL/SKILL.md" ]; then
  echo "Edited in gemini at .gemini/skills path." >> "$TEMP_DIR/.gemini/skills/$EDIT_SKILL/SKILL.md"

  RSYNC_OUTPUT=$(sh "$TEMP_DIR/_ai/reverse-sync.sh" 2>&1)
  if echo "$RSYNC_OUTPUT" | grep -q "syncing to _ai/"; then
    pass "Reverse sync detected external edit"
  else
    fail "Reverse sync did NOT detect external edit"
  fi

  if grep -q "Edited in gemini" "$TEMP_DIR/_ai/skills/$EDIT_SKILL/SKILL.md"; then
    pass "Edit synced back to _ai/"
  else
    fail "Edit NOT synced back to _ai/"
  fi
  if grep -q '.gemini/skills' "$TEMP_DIR/_ai/skills/$EDIT_SKILL/SKILL.md" 2>/dev/null; then
    fail "Reverse sync left resolved paths in _ai/ (should be placeholder)"
  else
    pass "Reverse sync restored {{SKILLS_DIR}} placeholder"
  fi
else
  fail "Could not test reverse sync — skill not found"
fi

# -------------------------------------------------------
echo ""
echo "=== Test: Unknown skills preserved ==="
if [ -f "$TEMP_DIR/.gemini/skills/upstream-only-skill/SKILL.md" ]; then
  if grep -q "I am upstream" "$TEMP_DIR/.gemini/skills/upstream-only-skill/SKILL.md"; then
    pass "Upstream-only skill preserved after build"
  else
    fail "Upstream-only skill content was modified"
  fi
else
  fail "Upstream-only skill was deleted by build"
fi

# -------------------------------------------------------
echo ""
echo "=== Test: Scripts copied with execute permission ==="
SCRIPT_TESTED=false
for skill_dir in "$TEMP_DIR/_ai/skills"/*/; do
  skill_name="$(basename "$skill_dir")"
  if [ -d "$skill_dir/scripts" ]; then
    for script in "$TEMP_DIR/.gemini/skills/$skill_name/scripts"/*.sh; do
      [ -f "$script" ] || continue
      if [ -x "$script" ]; then
        pass "$(basename "$script") is executable in .gemini/$skill_name"
      else
        fail "$(basename "$script") NOT executable in .gemini/$skill_name"
      fi
      SCRIPT_TESTED=true
    done
    if [ "$SCRIPT_TESTED" = true ]; then break; fi
  fi
done
if [ "$SCRIPT_TESTED" = false ]; then
  echo "  SKIP: No skills with scripts found"
fi

# -------------------------------------------------------
echo ""
echo "=== Test: Target config files ==="
for conf_file in "$TEMP_DIR/_ai/targets"/*.conf; do
  conf_name="$(basename "$conf_file" .conf)"
  TARGET_DIR="" SKILLS_SUBDIR="" WORKFLOW_DIR="" WORKFLOW_FORMAT=""
  source "$conf_file"
  if [ -n "$TARGET_DIR" ] && [ -n "$SKILLS_SUBDIR" ] && [ -n "$WORKFLOW_DIR" ] && [ -n "$WORKFLOW_FORMAT" ]; then
    pass "$conf_name.conf has all required fields"
  else
    fail "$conf_name.conf missing required fields"
  fi
done

# -------------------------------------------------------
echo ""
echo "=== Test: Invalid target config rejected ==="

# Missing field
cat > "$TEMP_DIR/_ai/targets/bad-missing.conf" <<'EOF'
TARGET_DIR=.bad
SKILLS_SUBDIR=skills
WORKFLOW_DIR=commands
EOF

if sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1; then
  fail "Build should fail with missing WORKFLOW_FORMAT"
else
  pass "Build fails on missing required field"
fi
rm -f "$TEMP_DIR/_ai/targets/bad-missing.conf"

# Unsupported format
cat > "$TEMP_DIR/_ai/targets/bad-format.conf" <<'EOF'
TARGET_DIR=.bad
SKILLS_SUBDIR=skills
WORKFLOW_DIR=commands
WORKFLOW_FORMAT=yaml
EOF

if sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1; then
  fail "Build should fail with unsupported WORKFLOW_FORMAT"
else
  pass "Build fails on unsupported WORKFLOW_FORMAT"
fi
rm -f "$TEMP_DIR/_ai/targets/bad-format.conf"

# -------------------------------------------------------
echo ""
echo "=== Test: Generic content pipeline ==="

# Single-target content
mkdir -p "$TEMP_DIR/_ai/content"
cat > "$TEMP_DIR/_ai/content/test-rule.md" <<'EOF'
---
targets: [windsurf]
output: rules/test-rule.md
trigger: model_decision
description: A test rule
---

Follow this rule. Use {{SKILLS_DIR}}/someskill.
EOF

sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1

if [ -f "$TEMP_DIR/.windsurf/rules/test-rule.md" ]; then
  pass "Content file created at correct output path"
  if grep -q 'trigger: model_decision' "$TEMP_DIR/.windsurf/rules/test-rule.md"; then
    pass "Extra frontmatter preserved in content"
  else
    fail "Extra frontmatter lost in content"
  fi
  if grep -q 'description: A test rule' "$TEMP_DIR/.windsurf/rules/test-rule.md"; then
    pass "Description preserved in content"
  else
    fail "Description lost in content"
  fi
  if grep -q '.windsurf/skills/someskill' "$TEMP_DIR/.windsurf/rules/test-rule.md"; then
    pass "SKILLS_DIR resolved in content"
  else
    fail "SKILLS_DIR not resolved in content"
  fi
  if grep -q 'targets:' "$TEMP_DIR/.windsurf/rules/test-rule.md"; then
    fail "targets: leaked into content output"
  else
    pass "targets: stripped from content output"
  fi
  if grep -q 'output:' "$TEMP_DIR/.windsurf/rules/test-rule.md"; then
    fail "output: leaked into content output"
  else
    pass "output: stripped from content output"
  fi
else
  fail "Content file not created for windsurf"
fi

if [ -f "$TEMP_DIR/.gemini/rules/test-rule.md" ]; then
  fail "Windsurf-only content incorrectly created for gemini"
else
  pass "Windsurf-only content correctly skipped for gemini"
fi

# Multi-target content
cat > "$TEMP_DIR/_ai/content/test-shared-rule.md" <<'EOF'
---
targets: [gemini, windsurf]
output: rules/shared-rule.md
description: Shared rule
---

Shared rule body.
EOF

sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1

if [ -f "$TEMP_DIR/.gemini/rules/shared-rule.md" ] && [ -f "$TEMP_DIR/.windsurf/rules/shared-rule.md" ]; then
  pass "Multi-target content created for both targets"
else
  fail "Multi-target content missing from one or both targets"
fi

# Content with fragment include
cat > "$TEMP_DIR/_ai/content/test-rule-with-include.md" <<'EOF'
---
targets: [windsurf]
output: rules/rule-with-include.md
description: Rule with include
---

Before include.
{{include:fragments/test-frag.md}}
After include.
EOF

sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1

if grep -q "This is shared content." "$TEMP_DIR/.windsurf/rules/rule-with-include.md" 2>/dev/null; then
  pass "Fragment resolved in content file"
else
  fail "Fragment NOT resolved in content file"
fi

# Missing output: field
cat > "$TEMP_DIR/_ai/content/test-bad-content.md" <<'EOF'
---
targets: [windsurf]
description: Missing output
---

Body.
EOF

if sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1; then
  fail "Build should fail when content is missing output:"
else
  pass "Build fails on missing output: in content"
fi
rm -f "$TEMP_DIR/_ai/content/test-bad-content.md"

# -------------------------------------------------------
echo ""
echo "=== Test: Escape mechanism ==="

# \{{ in source should become literal {{ in output
mkdir -p "$TEMP_DIR/_ai/skills/test-escape"
printf '# Escape Test\nUse \\{{SKILLS_DIR}} for paths.\nUse \\{{include:fragments/example.md}} for includes.\nReal: {{SKILLS_DIR}}/real-path.\n' > "$TEMP_DIR/_ai/skills/test-escape/SKILL.md"

sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1

built="$TEMP_DIR/.gemini/skills/test-escape/SKILL.md"
if grep -q '{{SKILLS_DIR}} for paths' "$built" 2>/dev/null; then
  pass "Escaped \\{{SKILLS_DIR}} became literal {{SKILLS_DIR}}"
else
  fail "Escaped \\{{SKILLS_DIR}} was not preserved"
fi
if grep -q '{{include:fragments/example.md}} for includes' "$built" 2>/dev/null; then
  pass "Escaped \\{{include:...}} became literal {{include:...}}"
else
  fail "Escaped \\{{include:...}} was not preserved"
fi
if grep -q '.gemini/skills/real-path' "$built" 2>/dev/null; then
  pass "Unescaped {{SKILLS_DIR}} still resolved"
else
  fail "Unescaped {{SKILLS_DIR}} was not resolved"
fi
if grep -q '\\{{' "$built" 2>/dev/null; then
  fail "Backslash-brace still present in output"
else
  pass "No \\{{ left in output"
fi

# -------------------------------------------------------
echo ""
echo "=== Test: Workflow validation ==="

# Missing description
cat > "$TEMP_DIR/_ai/workflows/test-no-desc.md" <<'EOF'
---
targets: [gemini]
---

Body without description.
EOF

if sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1; then
  fail "Build should fail when workflow missing description:"
else
  pass "Build fails on missing workflow description:"
fi
rm -f "$TEMP_DIR/_ai/workflows/test-no-desc.md"

# Missing targets
cat > "$TEMP_DIR/_ai/workflows/test-no-targets.md" <<'EOF'
---
description: No targets
---

Body without targets.
EOF

if sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1; then
  fail "Build should fail when workflow missing targets:"
else
  pass "Build fails on missing workflow targets:"
fi
rm -f "$TEMP_DIR/_ai/workflows/test-no-targets.md"

# -------------------------------------------------------
echo ""
echo "=== Test: Empty directories ==="

# Build should succeed even with empty source directories
rm -rf "$TEMP_DIR/_ai/skills/"* "$TEMP_DIR/_ai/workflows/"* "$TEMP_DIR/_ai/content/"*
mkdir -p "$TEMP_DIR/_ai/skills" "$TEMP_DIR/_ai/workflows" "$TEMP_DIR/_ai/content" "$TEMP_DIR/_ai/fragments"

if sh "$TEMP_DIR/_ai/build.sh" > /dev/null 2>&1; then
  pass "Build succeeds with empty source directories"
else
  fail "Build fails with empty source directories"
fi

# -------------------------------------------------------
echo ""
echo "=== Test: Status file ==="
if [ -f /tmp/ai-skills-build.status ]; then
  status=$(cat /tmp/ai-skills-build.status)
  if [ "$status" = "ok" ]; then
    pass "Status file reports ok"
  else
    pass "Status file exists (current: $status)"
  fi
else
  echo "  SKIP: Status file not present (watcher not running)"
fi

# --- Summary ---
echo ""
echo "=============================="
echo "  Results: $PASSED passed, $FAILED failed"
if [ $FAILED -gt 0 ]; then
  echo -e "$ERRORS"
  echo "=============================="
  exit 1
else
  echo "  All tests passed!"
  echo "=============================="
  exit 0
fi
