---
name: edit-ai
description: Edits existing content in the _ai/ build system — skills, fragments, workflows, or content files. Identifies what needs to change, suggests the edit, applies it, and verifies the build still passes.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "edit the skill", "update the fragment", "modify the workflow", or "change the content"
- User says "add X to the Y skill", "remove the section about Z", or "refactor this skill"
- User wants to update an existing _ai/ file (not create a new one — use `create-skill`, `create-fragment`, `create-workflow`, or `create-content` for that)
- User says "the skill is wrong", "fix the skill", or "the fragment needs updating"
- User wants to add a fragment reference to an existing skill or workflow
- User wants to change which targets a workflow or content file applies to

## RELATED SKILLS

| Skill | When to Use |
|-------|-------------|
| `create-fragment` | If the edit requires a new reusable block — create the fragment first, then include it |
| `create-skill` | If the user actually wants a new skill, not an edit to an existing one |
| `create-workflow` | If the user actually wants a new workflow, not an edit |
| `create-content` | If the user actually wants new content, not an edit |

## CONTEXT: THE _ai/ BUILD SYSTEM

This project uses a local `_ai/` directory as the single source of truth for AI tool configurations. A build script generates tool-specific copies for each configured target (`.gemini/`, `.windsurf/`).

### Directory Structure

```
_ai/
├── skills/          # Each skill is a directory with SKILL.md (+ optional scripts/)
├── workflows/       # Markdown files with frontmatter (description, targets)
├── fragments/       # Plain markdown — no frontmatter, no nested includes
├── content/         # Markdown with frontmatter (targets, output) for tool-specific content
└── targets/         # .conf files defining target tools
```

### Key Rules

1. **Skills** have frontmatter with `name:` and `description:`. They use `\{{SKILLS_DIR}}` for script paths and `\{{include:fragments/<name>.md}}` for shared blocks.
2. **Workflows** have frontmatter with `description:` and `targets:`. The body is the prompt.
3. **Fragments** are plain markdown — NO frontmatter, NO `\{{include:...}}` (no nesting).
4. **Content** has frontmatter with `targets:` and `output:`. Extra frontmatter keys are preserved.
5. **Escape mechanism:** Use `\{{` in source to produce literal `{{` in output (for documentation examples).
6. **Never edit files directly** in `.gemini/` or `.windsurf/` — always edit in `_ai/` and let the build propagate.

## INSTRUCTIONS

{{include:fragments/plan-then-execute.md}}

### Step 1: Identify What to Edit (Understand)

1. **Clarify the user's request.** Ask if needed:
   - What change do they want? (add content, remove content, restructure, fix an error)
   - Which file? If they mention a skill/workflow/fragment by name, locate it.
2. **Find the file.** Search in this order:
   - `_ai/skills/<name>/SKILL.md` — if the user mentions a skill name
   - `_ai/workflows/<name>.md` — if they mention a workflow or command
   - `_ai/fragments/<name>.md` — if they mention a fragment or shared block
   - `_ai/content/<name>.md` — if they mention content, rules, or tool-specific files
3. **Read the file thoroughly.** Understand its full content before suggesting changes.
4. **Check dependencies:**
   - If editing a fragment: which skills/workflows include it? (`grep -r '\{{include:fragments/<name>.md}}' _ai/`)
   - If editing a skill: does it have scripts in `scripts/`? Are other skills or workflows referencing it by name?
   - If changing targets: will the content still be valid for each target?
5. **State your understanding** to the user: "You want to [change X] in [file Y]. This file is [used by Z]."

### Step 2: Design the Edit (Plan)

Present the proposed changes clearly:

- **File:** The exact path being edited
- **Current content:** Show the relevant section(s) that will change
- **Proposed change:** Show what it will look like after the edit
- **Impact:** List any files that depend on this file and whether they'll be affected
- **Risks:** Anything that could break (e.g., removing a fragment that's still included elsewhere)

{{include:fragments/fragment-extraction.md}}

If the change involves:
- **Adding a fragment reference:** Verify the fragment exists. If not, suggest creating it first with `create-fragment`.
- **Changing frontmatter fields:** Verify the new values are valid (e.g., target names exist in `_ai/targets/`).
- **Removing content:** Check if anything references the removed section.

**Wait for explicit approval** before making changes.

### Step 3: Apply the Edit (Execute)

1. **Make the edit** to the source file in `_ai/`.
2. **Read the file back** to confirm the edit was applied correctly.
3. If the edit involved frontmatter changes, verify the structure is valid:
   - Starts with `---`
   - All required fields present
   - Closes with `---`
4. If the edit added or changed a `\{{include:...}}` reference, verify the target fragment exists.

### Step 4: Validate

{{include:fragments/validate-ai-changes.md}}

Additionally:
- If the edit affected a fragment, verify all files that include it still make sense with the new content.
- Present a summary of what was changed and what was verified.

## CRITICAL RULES

- **Always edit in `_ai/`, never in `.gemini/` or `.windsurf/`.** The build propagates changes automatically.
- **Read before editing.** Never suggest changes to a file you haven't read in full.
- **Check dependencies.** Before editing a fragment, check what includes it. Before removing content from a skill, check if workflows reference it.
- **Preserve escape syntax.** If the file uses `\{{` for documentation examples, do NOT remove the backslash. This is intentional — it produces literal `{{` in output.
- **Run the linter.** Always run `bash _ai/lint.sh` after editing to catch errors.
- **Run the build.** Always run `sh _ai/build.sh` after linting to verify the output.
- **Plan before editing.** Present the proposed change and get approval before modifying any file.
- **Fragment rules:** Fragments must NOT have frontmatter and must NOT include other fragments.
- **Frontmatter rules:** Skills need `name:` and `description:`. Workflows need `description:` and `targets:`. Content needs `targets:` and `output:`.
