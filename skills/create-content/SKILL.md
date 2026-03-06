---
name: create-content
description: Creates a new content file in the _ai/ build system. Content files are generic configurations (rules, prompts, settings) that are built to specific targets based on frontmatter routing.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "create a rule", "add a rule", or "make a new rule for windsurf/gemini"
- User says "create content", "add content to the AI config"
- User wants to add tool-specific configuration (rules, prompts, settings) managed by the build system
- User says "I want this rule to apply to windsurf only" or "add this rule to both tools"
- User wants a configuration file that uses fragments or the SKILLS_DIR placeholder

## CONTEXT: THE _ai/ BUILD SYSTEM

This project uses a local `_ai/` directory as the single source of truth for AI tool configurations. A build script generates tool-specific copies for each configured target (`.gemini/`, `.windsurf/`, etc.).

### How Content Files Work

Content files are the generic pipeline — any file type that isn't a skill or workflow. They support:

1. **Target routing** via `targets:` frontmatter — controls which AI tools receive the file
2. **Output path** via `output:` frontmatter — specifies where the file lands relative to the target directory
3. **Fragment includes** via `\{{include:fragments/<name>.md}}` — reusable text blocks inlined at build time
4. **Path placeholders** via `\{{SKILLS_DIR}}` — resolved per target during build
5. **Extra frontmatter** — all keys except `targets:` and `output:` are preserved in the output

Content files live in `_ai/content/`. For example, `targets: [windsurf]` + `output: rules/my-rule.md` → `.windsurf/rules/my-rule.md`.

### Existing Content and Fragments

Before creating new content, check `_ai/content/` and `_ai/fragments/` for existing files.

### Available Targets

Check `_ai/targets/` — each `.conf` file defines a target. Use the config file name (without `.conf`) in the `targets:` array.

## INSTRUCTIONS

### Step 1: Understand What Content to Create

Clarify with the user:
- **What type of content?** (rule, prompt template, configuration)
- **Which AI tools should receive it?** (windsurf only, gemini only, or both?)
- **Where should it appear?** (e.g., `rules/`, `prompts/`)
- **Does it need fragments?** (reusable text blocks)

### Step 2: Check for Existing Content and Fragments

1. List existing content in `_ai/content/`
2. List existing fragments in `_ai/fragments/`
3. If needed, create a fragment first using the `create-fragment` skill

### Step 3: Plan Fragment Extraction

{{include:fragments/fragment-extraction.md}}

### Step 4: Write the Content File

Create `_ai/content/<name>.md` with this structure:

```markdown
---
targets: [windsurf]
output: rules/<name>.md
description: <What this content does>
<any other frontmatter keys as needed>
---

<Body content here>

\{{include:fragments/<relevant-fragment>.md}}
```

**Required frontmatter:**
- `targets:` — Array of target names (must match config names in `_ai/targets/`)
- `output:` — Output path relative to target dir (e.g., `rules/my-rule.md`)

**Optional frontmatter:** All other keys (e.g., `description`, `trigger`) are preserved in the output.

**Body guidelines:**
1. Start with a heading (`#`)
2. Be prescriptive — "Never do X", not "You should avoid X"
3. Use `\{{include:fragments/<name>.md}}` for shared instruction blocks
4. Use `\{{SKILLS_DIR}}` if referencing skill script paths
5. One topic per content file

### Step 5: Validate

1. **Read back the file** to confirm correctness

{{include:fragments/validate-ai-changes.md}}

## CRITICAL RULES

- **Location:** Content files MUST be in `_ai/content/`. Never create rules directly in `.gemini/` or `.windsurf/`.
- **targets: required:** Every content file must specify which AI tools receive it.
- **output: required:** Every content file must specify where it lands. Omitting causes a build error.
- **Use fragments:** Use `\{{include:fragments/<name>.md}}` for shared instructions. Check existing fragments first.
- **Use create-fragment first:** Create missing fragments before referencing them.
- **Match target names:** Values in `targets:` must match config names in `_ai/targets/`.
- **Run validation:** Always run `sh _ai/validate.sh` after creating content to catch errors.
