---
name: create-workflow
description: Creates a new shared workflow in the _ai/ build system. Workflows are executable commands that generate as TOML (Gemini commands) or Markdown (Windsurf workflows) depending on the target.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "create a workflow", "add a workflow", "make a command", or "add a gemini command"
- User wants to create an executable AI command that can be triggered by name
- User says "create a review command", "add a refactor workflow", or similar
- User wants the same command available in both Gemini and Windsurf
- User wants to create a tool-specific command (e.g., "windsurf-only workflow")

## CONTEXT: THE _ai/ BUILD SYSTEM

This project uses a local `_ai/` directory as the single source of truth for AI tool configurations. A build script generates tool-specific copies for each configured target.

### How Workflows Work

1. Workflow source files live in `_ai/workflows/<name>.md` with YAML frontmatter
2. The build generates the correct format per target:
   - **Gemini** → `.gemini/commands/<name>.toml` (TOML with `description` and `prompt = """..."""`)
   - **Windsurf** → `.windsurf/workflows/<name>.md` (Markdown with YAML frontmatter)
3. The `targets:` frontmatter controls which AI tools receive the workflow
4. `\{{include:fragments/<name>.md}}` is resolved during build — fragment content is inlined
5. `\{{SKILLS_DIR}}` is replaced with the target-specific path
6. Extra frontmatter keys (like `auto_execution_mode`) pass through to MD format only (Windsurf). TOML (Gemini) only uses `description` and `prompt`

### Existing Resources

Before creating, check:
- `_ai/workflows/` — existing workflows
- `_ai/fragments/` — reusable text blocks
- `_ai/skills/` — skills the workflow can reference by name
- `_ai/targets/` — available targets

## INSTRUCTIONS

### Step 1: Understand the Workflow's Purpose

Clarify with the user:
- **What action** does this workflow perform?
- **Which AI tools should have it?** (gemini, windsurf, or both?)
- **Does it use existing skills?** (reference them by name)
- **Does it need fragments?** (reusable instruction blocks)

### Step 2: Check for Existing Workflows, Skills, and Fragments

1. Check `_ai/workflows/` for similar workflows
2. Check `_ai/skills/` for skills to reference
3. Check `_ai/fragments/` for reusable blocks
4. If needed, create a fragment first using the `create-fragment` skill

### Step 3: Choose a Workflow Name

The file name (without `.md`) becomes the command name:
- Lowercase, hyphen-separated (e.g., `review.md`, `refactor.md`)
- Action-oriented — describes what the command does
- Short — users type this name to invoke the command

### Step 4: Plan Fragment Extraction

{{include:fragments/fragment-extraction.md}}

### Step 5: Write the Workflow File

Create `_ai/workflows/<name>.md`:

```markdown
---
description: <One-line description>
targets: [gemini, windsurf]
---

<Workflow body — instructions for the AI when this command is invoked>
```

**Required frontmatter:**
- `description:` — Shown in command listings
- `targets:` — Array of target names

**Optional frontmatter:**
- `auto_execution_mode: 0` — Windsurf-only, requires manual approval per step
- Extra keys are preserved in MD output, ignored in TOML output

**Body guidelines:**
1. **Write as a prompt** — second person ("You are...", "Your task is to...")
2. **Be detailed and prescriptive** — numbered steps, specific focus areas, explicit constraints
3. **Reference skills** by name if the workflow should use them
4. **Use fragments** via `\{{include:fragments/<name>.md}}` for shared blocks
5. **Use `\{{SKILLS_DIR}}`** for skill script paths
6. **Include constraints** — what NOT to do

### Step 6: Consider Creating Supporting Fragments

Extract generic sections into fragments using `create-fragment`, then include with `\{{include:fragments/<name>.md}}`.

### Step 7: Validate

1. **Read back the file** to confirm correctness

{{include:fragments/validate-ai-changes.md}}

## CRITICAL RULES

- **Location:** Workflows MUST be in `_ai/workflows/`. Never create commands directly in `.gemini/commands/` or `.windsurf/workflows/`.
- **description: required:** Every workflow must have a description.
- **targets: required:** Every workflow must specify target tools.
- **Use fragments:** Use `\{{include:fragments/<name>.md}}` for shared instructions. Check existing fragments first.
- **Use create-fragment first:** Create missing fragments before referencing them.
- **Reference skills by name:** Mention skills the AI should invoke during execution.
- **Write as a prompt:** The body is what the AI receives — direct instructions, not documentation.
- **Match target names:** Values in `targets:` must match config names in `_ai/targets/`.
- **Extra frontmatter awareness:** Extra fields like `auto_execution_mode` only work in MD output (Windsurf).
- **Run validation:** Always run `sh _ai/validate.sh` after creating a workflow to catch errors.
