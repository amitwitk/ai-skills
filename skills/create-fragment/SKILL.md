---
name: create-fragment
description: Creates a reusable fragment in the _ai/ build system. Fragments are shared text blocks that can be included in skills, workflows, and content files via the include directive.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "create a fragment", "add a fragment", or "make a reusable block"
- User wants to extract repeated text from multiple skills/workflows into a shared block
- User identifies common instructions that appear across multiple AI configurations
- User says "this should be reusable" or "I want to share this across skills"

## CONTEXT: THE _ai/ BUILD SYSTEM

This project uses a local `_ai/` directory as the single source of truth for AI tool configurations. A build script generates tool-specific copies for `.gemini/` and `.windsurf/` (and any other configured targets).

Fragments are reusable text blocks stored in `_ai/fragments/`. Any file processed by the build system (skills, workflows, content) can include a fragment using the `\{{include:fragments/<filename>}}` directive. The build resolves these directives inline — the fragment content replaces the directive in the output.

### How Fragments Work

1. A fragment file lives at `_ai/fragments/<name>.md`
2. Any skill, workflow, or content file references it with the directive: `\{{include:fragments/<name>.md}}`
3. During build, the directive is replaced with the fragment's full content
4. Fragments themselves can use `\{{SKILLS_DIR}}` placeholders (resolved per target)
5. Fragments **cannot** include other fragments (no recursive includes)

### Existing Fragments

Before creating a new fragment, check what already exists:

```
_ai/fragments/
```

Read each file to understand its purpose and avoid duplication.

## INSTRUCTIONS

### Step 1: Identify the Reusable Content

Ask the user (or determine from context) what content should be extracted into a fragment. Good candidates for fragments:

- Instructions that appear in 2+ skills or workflows (e.g., lint steps, testing guidelines)
- Standard procedures that should stay consistent across all AI tools (e.g., commit conventions, file naming)
- Tool-specific command sequences that multiple skills reference (e.g., build commands, test runners)
- Boilerplate sections like "after making changes" or "before submitting"

### Step 2: Check for Existing Fragments

Read the contents of `_ai/fragments/` to see if a similar fragment already exists. If one does:
- **If it covers the same topic:** Update the existing fragment instead of creating a new one
- **If it partially overlaps:** Decide whether to extend the existing one or create a separate, more specific fragment

### Step 3: Choose a Clear File Name

The file name should be:
- Lowercase, hyphen-separated (e.g., `lint-pipeline.md`, `test-guidelines.md`, `commit-conventions.md`)
- Descriptive of the content's purpose, not where it's used
- Short but unambiguous

### Step 4: Write the Fragment Content

Create the file at `_ai/fragments/<name>.md` with the following guidelines:

1. **Start with a heading** (###) that describes the section — this heading will appear inline wherever the fragment is included, so it should make sense in context
2. **Be self-contained** — the fragment should read naturally when dropped into any skill or workflow
3. **Use the SKILLS_DIR placeholder** (`\{{SKILLS_DIR}}`) if the fragment references script paths — this gets resolved per target during build
4. **Keep it focused** — one topic per fragment. If you need to cover multiple topics, create multiple fragments
5. **Do NOT include frontmatter** (no `---` blocks) — fragments are raw content, not standalone documents
6. **Do NOT use include directives** inside fragments — nested includes are not supported

### Step 5: Verify the Fragment

After creating the fragment:

1. **Read it back** to confirm it looks correct
2. **Check for include directives** inside the fragment — these are NOT supported and must be removed
3. **Verify the heading level** makes sense when included in a skill (skills typically use `##` for top-level sections, so fragment headings should be `###` or lower)

### Step 6: Show Usage

Tell the user how to reference the new fragment. Provide the exact include directive they should add to their skills/workflows/content:

```
\{{include:fragments/<name>.md}}
```

Suggest which existing skills, workflows, or content files could benefit from including this fragment.

### Step 7: Validate

{{include:fragments/validate-ai-changes.md}}

Note: The fragment itself won't produce direct output — it only appears when included by another file that gets built.

## CRITICAL RULES

- **Location:** Fragments MUST be created in `_ai/fragments/`. Never put fragments in `.gemini/` or `.windsurf/` directly.
- **No frontmatter:** Fragments are raw content blocks, not documents with YAML headers.
- **No nested includes:** Fragments cannot include other fragments.
- **Heading levels:** Use `###` or lower so they nest correctly inside skills and workflows.
- **No duplication:** Always check existing fragments before creating a new one.
- **Self-contained:** The fragment must make sense when inserted into any context. Don't assume what comes before or after it.
