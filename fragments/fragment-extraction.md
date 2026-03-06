### Fragment Extraction Analysis

Before writing the final content, analyze it for **potentially reusable sections** — blocks that could benefit other skills, workflows, or content files.

**How to identify fragment candidates:**
1. Look at the content you're about to write. Is any section generic enough to appear in 2+ files? (e.g., verification steps, coding conventions, tool usage patterns, common workflows)
2. Check existing skills and workflows — do any of them contain similar instructions that could be replaced by a shared fragment?
3. Even if no existing file uses this pattern *yet*, ask: "Would a future skill/workflow likely need this same block?"

**If you identify a fragment candidate:**
1. **Plan it explicitly** — add fragment creation as a step in your implementation plan, before writing the main file.
2. **Create the fragment first** using the `create-fragment` skill (fragments must exist before they can be referenced).
3. **Use the fragment** in your main file via `\{{include:fragments/<name>.md}}`.
4. **Suggest retroactive adoption** — if existing skills/workflows have similar content that could be replaced by this new fragment, list them and offer to update them.

**Do NOT skip this step.** The goal is to keep `_ai/` content DRY — every repeated instruction block is a maintenance risk. When one copy is updated, the others become stale.
