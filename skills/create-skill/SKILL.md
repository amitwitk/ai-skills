---
name: create-skill
description: Creates a new shared skill in the _ai/ build system. Skills are detailed instruction sets that guide AI tools through complex tasks. They are built to all configured targets (.gemini/, .windsurf/, etc.).
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "create a skill", "add a new skill", or "make a skill for X"
- User wants to teach the AI tool a repeatable multi-step process
- User describes a complex task that should be codified as reusable instructions
- User says "I want all my AI tools to know how to do X"
- User wants to formalize a workflow they keep repeating manually

## CONTEXT: THE _ai/ BUILD SYSTEM

This project uses a local `_ai/` directory as the single source of truth for AI tool configurations. A build script generates tool-specific copies for each configured target (`.gemini/`, `.windsurf/`, etc.).

### How Skills Work

1. Each skill is a directory under `_ai/skills/<skill-name>/` containing at minimum a `SKILL.md` file
2. Skills can optionally include a `scripts/` subdirectory with helper scripts (`.sh` files)
3. The build copies each skill to every target's skills directory (e.g., `.gemini/skills/<skill-name>/`, `.windsurf/skills/<skill-name>/`)
4. The `\{{SKILLS_DIR}}` placeholder in `SKILL.md` is replaced with the target-specific path during build (e.g., `.gemini/skills` or `.windsurf/skills`)
5. The `\{{include:fragments/<name>.md}}` directive is resolved during build — it inlines the fragment content
6. Skills support bidirectional sync — edits made in `.gemini/skills/` or `.windsurf/skills/` during a session are synced back to `_ai/skills/` automatically

### Existing Skills

Before creating a new skill, review what already exists in `_ai/skills/`. Read each skill's `SKILL.md` to understand its purpose and avoid overlap.

### Available Fragments

Before writing the skill content, check available fragments in `_ai/fragments/` that can be reused.

## INSTRUCTIONS

### Step 1: Understand the Skill's Purpose

Clarify with the user (or determine from context):
- **What task** does this skill perform? (e.g., "review PR comments", "create a React component")
- **When should it trigger?** (e.g., "when user says 'review PR'", "when building a new component")
- **What inputs** does it need from the user? (e.g., file paths, component names, branch names)
- **What outputs** does it produce? (e.g., code files, terminal commands, analysis reports)

### Step 2: Check for Existing Skills and Fragments

1. **List existing skills** in `_ai/skills/` — check if a similar skill exists that could be extended instead
2. **List existing fragments** in `_ai/fragments/` — identify reusable blocks the new skill should include
3. If any repeated instruction block in the new skill could benefit other skills too, **create a fragment first** using the `create-fragment` skill, then include it in this skill

### Step 3: Choose a Skill Name

The directory name should be:
- Lowercase, hyphen-separated (e.g., `frontend-test-architect`, `create-workflow`)
- Descriptive of the skill's domain and action
- Prefixed with a domain when part of a family (e.g., `frontend-*` for frontend skills)

### Step 4: Plan Fragment Extraction

{{include:fragments/fragment-extraction.md}}

### Step 5: Write the SKILL.md

Create `_ai/skills/<skill-name>/SKILL.md` following this structure:

**Required frontmatter:** `name:` and `description:` in YAML between `---` delimiters.

**Required sections:**
- **WHEN TO USE THIS SKILL** — 3-5 trigger phrases (natural language patterns that activate the skill)
- **TOOLS** — Only if the skill has helper scripts. Reference using `\{{SKILLS_DIR}}/<skill-name>/scripts/<script>.sh`
- **INPUTS** — What information the skill needs
- **INSTRUCTIONS** — Detailed step-by-step instructions. Be prescriptive ("do X", not "you could do X")
- **CRITICAL RULES** — Non-negotiable constraints

#### Using Fragments in Skills

Use `\{{include:fragments/<name>.md}}` to inline reusable text blocks. The build resolves these at build time.

**When to use a fragment:**
- Instructions that also appear in other skills (e.g., lint steps)
- Standard procedures that should stay consistent (e.g., commit conventions)
- Sections generic enough to be useful elsewhere

If no suitable fragment exists, create one first using the `create-fragment` skill.

#### Using the SKILLS_DIR Placeholder

If the skill has helper scripts, reference them using `\{{SKILLS_DIR}}`:

```
Usage: `sh \{{SKILLS_DIR}}/my-skill/scripts/helper.sh <arg>`
```

**Never** hardcode `.gemini/skills/` or `.windsurf/skills/` — the placeholder ensures the correct path per target.

### Step 6: Add Helper Scripts (Optional)

If the skill needs shell scripts:

1. Create `_ai/skills/<skill-name>/scripts/`
2. Add `.sh` files with executable logic
3. Scripts are copied as-is and made executable during build
4. Reference in SKILL.md using `\{{SKILLS_DIR}}/<skill-name>/scripts/<script>.sh`

### Step 7: Consider Creating Supporting Fragments

Review the skill content. Extract generic sections into fragments using `create-fragment`, then include them with `\{{include:fragments/<name>.md}}`.

### Step 8: Validate

1. **Read back the SKILL.md** to confirm correctness
2. **Check for hardcoded paths** — replace `.gemini/` or `.windsurf/` with `\{{SKILLS_DIR}}`
3. **Check fragment references** — ensure every `\{{include:...}}` points to an existing fragment

{{include:fragments/validate-ai-changes.md}}

## CRITICAL RULES

- **Location:** Skills MUST be created in `_ai/skills/<skill-name>/`. Never create skills directly in `.gemini/skills/` or `.windsurf/skills/`.
- **No hardcoded paths:** Never use `.gemini/skills/` or `.windsurf/skills/` in SKILL.md. Always use `\{{SKILLS_DIR}}`.
- **Use fragments:** If a section contains reusable instructions, extract to a fragment. Check existing fragments first.
- **Frontmatter required:** Every SKILL.md must have `name:` and `description:`.
- **WHEN TO USE THIS SKILL required:** Every skill must have trigger phrases.
- **Prescriptive, not suggestive:** Write "Run X" not "You might want to run X".
- **Self-contained:** The skill should work without external documentation.
- **Run validation:** Always run `sh _ai/validate.sh` after creating a skill to catch errors.
