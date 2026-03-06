# _ai/ — Single Source of Truth for AI Tool Skills

This directory solves the duplication problem between `.gemini/` and `.windsurf/`. Edit skills, workflows, and fragments once here — a build script generates the tool-specific copies automatically.

## How It Works

```
_ai/
├── build.sh                  # Generates target dirs from this source
├── lint.sh                   # Validates all content before build (with file:line errors)
├── validate.sh               # Runs lint + build + tests in one command
├── reverse-sync.sh           # Syncs edits from target dirs back to _ai/
├── watch.sh                  # Bidirectional file watcher (managed by launchd)
├── test.sh                   # Automated tests for the build infrastructure
├── targets/                  # Target configs (one .conf per AI tool)
│   ├── gemini.conf
│   └── windsurf.conf
├── skills/                   # Shared skills → each target's skills dir
├── workflows/                # Shared workflows → TOML or MD per target
├── fragments/                # Reusable text blocks, included via {{include:fragments/...}}
└── content/                  # Generic content (rules, prompts, etc.) with targets: and output: frontmatter
```

**Gemini-only tracked content** (catalog-expert, tilt-doctor, commands/, settings.json) is managed by git directly — `_ai/` doesn't touch it.

## Key Features

### Path Placeholder: `{{SKILLS_DIR}}`

Skills reference scripts using `{{SKILLS_DIR}}`. The build replaces it per target:
- `{{SKILLS_DIR}}/frontend-test-architect/scripts/run-test.sh`
- becomes `.gemini/skills/frontend-test-architect/scripts/run-test.sh` (or `.windsurf/skills/...`)

### Escape Mechanism: `\{{`

Use `\{{` in source files to produce a literal `{{` in output without processing. This is essential for meta-skills that document template syntax:
- `\{{SKILLS_DIR}}` in source → `{{SKILLS_DIR}}` in output (not resolved)
- `\{{include:...}}` in source → `{{include:...}}` in output (not resolved)

### Fragments: `{{include:fragments/...}}`

Reusable text blocks shared across skills and workflows. Any file in `_ai/` can include a fragment:
```markdown
## After making changes

{{include:fragments/lint-pipeline.md}}
```
The build resolves the include inline — the fragment content replaces the directive.

Available fragments:

| Fragment | Purpose |
|----------|---------|
| `lint-pipeline.md` | Prettier + ESLint steps for code changes |
| `plan-then-execute.md` | Universal 4-phase protocol: Understand → Plan → Execute → Verify |
| `verify-work.md` | Post-implementation verification checklist |
| `validate-ai-changes.md` | How to run `sh _ai/validate.sh` and verify output |
| `fragment-extraction.md` | Instructions to identify and extract reusable patterns into fragments |
| `related-skills-usage.md` | How to delegate to related skills |
| `glab-project-detection.md` | Dynamic GitLab project path detection (replaces hardcoded paths) |

### Workflows (Gemini Commands + Windsurf Workflows)

Write one markdown file with a `targets` field. The build generates the correct format per tool:

```markdown
---
description: My shared workflow
targets: [gemini, windsurf]
---

## Instructions
Shared logic here...
```

- **Gemini** → `.gemini/commands/my-workflow.toml` (TOML with `prompt = """..."""`)
- **Windsurf** → `.windsurf/workflows/my-workflow.md` (MD with YAML frontmatter)
- Extra frontmatter keys (like `auto_execution_mode`) are passed through to Windsurf only.

### Bidirectional Skill Sync

| You edit in... | What happens |
|----------------|-------------|
| `_ai/skills/` | Forward build → updates both `.gemini/skills/` and `.windsurf/skills/` |
| `.gemini/skills/` (e.g., during a Gemini session) | Reverse sync → `_ai/skills/` → forward build → `.windsurf/skills/` |
| `.windsurf/skills/` (e.g., during a Windsurf session) | Reverse sync → `_ai/skills/` → forward build → `.gemini/skills/` |

Reverse sync uses MD5 hashes to detect real external edits (ignores differences from escape resolution).

### Linter

The linter validates all `_ai/` content before the build runs, with **file:line** error locations:

```bash
bash _ai/lint.sh
```

Example output: `ERROR: skills/my-skill/SKILL.md:3 missing 'description:' in frontmatter`

Checks performed:
- **Skills:** frontmatter exists, `name:` and `description:` present, no hardcoded target paths, include references point to existing fragments
- **Workflows:** frontmatter exists, `description:` and `targets:` present, target names are valid
- **Content:** `targets:` and `output:` present, target names are valid
- **Fragments:** no frontmatter (plain text only), no nested includes
- **Target configs:** all required fields present, `WORKFLOW_FORMAT` is `toml` or `md`

The linter runs automatically before every build (wired into `watch.sh`). If linting fails, the build is skipped.

### Notifications

Build and lint results are reported via macOS notifications (using `terminal-notifier`):

- **Lint/build failure** → notification with file:line error details + Basso error sound
- **Build success** → notification + Glass sound
- **Deduplication** — same status doesn't re-notify (no spam)
- **Status file** → `/tmp/ai-skills-build.status` (check with `cat /tmp/ai-skills-build.status`)

### Meta-Skills

Built-in skills teach AI tools how to manage `_ai/` content:

| Skill | Purpose |
|-------|---------|
| `create-fragment` | Create reusable text blocks in `_ai/fragments/` |
| `create-skill` | Create shared skills in `_ai/skills/` |
| `create-content` | Create target-specific content in `_ai/content/` |
| `create-workflow` | Create shared workflows in `_ai/workflows/` |
| `edit-ai` | Edit existing skills, fragments, workflows, or content |

All meta-skills follow the same pattern:
1. Understand the request and check existing content
2. **Analyze for reusable fragments** — extract shared patterns before writing
3. Plan the change and present for approval
4. Execute and **validate** (`sh _ai/validate.sh` — runs lint + build + tests)

### Cross-Skill Orchestration

Skills reference each other via **RELATED SKILLS** tables. For example, `component-builder` knows to invoke `inventory-mapper` before building and `styling-specialist` after. Key chains:

- **Design-to-code:** `functional-architect` → `inventory-mapper` → `component-builder` → `styling-specialist` → `test-architect` → `storybook-creator`
- **Jira ticket:** `jira-frontend-engineer` orchestrates the full chain above
- **PR workflow:** `open-pr` → `pr-reviewer` for self-review
- **PR feedback:** `pr-fix-comments` → `test-architect` / `styling-specialist` as needed

## Validation

Run all checks in one command:

```bash
sh _ai/validate.sh
```

This runs lint → build → tests sequentially, failing fast on the first error.

## Auto-Rebuild Triggers

| Trigger | Mechanism |
|---------|-----------|
| Save a file in `_ai/`, `.gemini/skills/`, or `.windsurf/skills/` | `fswatch` + launchd (background, starts on login) |
| `git pull` / merge | post-merge git hook (`.git/hooks/post-merge`) |
| Manual | `sh _ai/build.sh` |

## Setup (First Time)

```bash
# 1. Install dependencies
brew install fswatch terminal-notifier

# 2. Load the launchd watcher
launchctl load ~/Library/LaunchAgents/com.amitwitk.ai-skills-watcher.plist

# 3. Add _ai/ to local git exclude
echo '_ai/' >> .git/info/exclude

# 4. Run the initial validation
sh _ai/validate.sh
```

## Adding a New AI Tool Target

Create a config file at `_ai/targets/<toolname>.conf`:

```bash
# Example: cursor.conf
TARGET_DIR=.cursor
SKILLS_SUBDIR=skills
WORKFLOW_DIR=commands
WORKFLOW_FORMAT=toml   # "toml" or "md"
```

That's it — no code changes needed. The build, reverse sync, linter, and watcher all read from `_ai/targets/*.conf` dynamically.

For tool-specific content (rules, prompts, etc.), add files to `_ai/content/` with the appropriate `targets:` field.

## Adding Content

**Shared skill:**
Edit `_ai/skills/<name>/SKILL.md`. Or edit directly in `.gemini/skills/` or `.windsurf/skills/` during a session — reverse sync handles it.

**Shared workflow (both tools):**
Create `_ai/workflows/my-workflow.md` with `targets: [gemini, windsurf]`.

**Tool-specific workflow:**
Use `targets: [windsurf]` or `targets: [gemini]`.

**Generic content (rules, prompts, configs, etc.):**
Create a file in `_ai/content/` with `targets:` and `output:` frontmatter:

```markdown
---
targets: [windsurf]
output: rules/my-rule.md
description: My rule description
trigger: model_decision
---

Rule body here. Supports {{include:...}} and {{SKILLS_DIR}}.
```

The `output:` path is relative to the target directory (e.g., `rules/my-rule.md` → `.windsurf/rules/my-rule.md`). All other frontmatter (except `targets:` and `output:`) is preserved in the output.

**Reusable fragment:**
Create `_ai/fragments/my-fragment.md`, then reference with `{{include:fragments/my-fragment.md}}` in any skill, workflow, or content file.

**When a teammate adds a new skill upstream:**
After `git pull`, it appears in `.gemini/skills/`. The build leaves it alone. Move it to `_ai/skills/` if you want it synced to both tools.

## Tests

Run the test suite to verify the build infrastructure works correctly:

```bash
sh _ai/test.sh
```

85 tests covering: forward build, SKILLS_DIR replacement, escape mechanism, include resolution, TOML/MD workflow generation, extra frontmatter, single-target workflows, reverse sync, upstream skill preservation, script permissions, target config validation, generic content pipeline, workflow validation, and empty directory handling.

## Troubleshooting

**Check watcher status:**
```bash
launchctl list | grep ai-skills
```

**View watcher logs:**
```bash
cat /tmp/ai-skills-watcher.log
```

**Check build status:**
```bash
cat /tmp/ai-skills-build.status
```

**Run full validation:**
```bash
sh _ai/validate.sh
```

**Run linter only:**
```bash
bash _ai/lint.sh
```

**Restart watcher:**
```bash
launchctl unload ~/Library/LaunchAgents/com.amitwitk.ai-skills-watcher.plist
launchctl load ~/Library/LaunchAgents/com.amitwitk.ai-skills-watcher.plist
```

**Manual rebuild:**
```bash
sh _ai/build.sh
```

**See what upstream changed after a pull:**
```bash
git diff HEAD@{1} -- .gemini/ .windsurf/
```
