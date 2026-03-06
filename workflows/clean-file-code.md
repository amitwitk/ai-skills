---
description: Refactor and clean up a single file — simplify complex code, improve readability, and verify with tests.
targets: [windsurf, gemini]
---

## Inputs
- **file**: The absolute path to the file to clean up.

## Steps

1. **Read the file**
   Read the entire target file to understand its structure, imports, exports, and logic.

2. **Identify problems**
   Analyse the file for:
   - Overly complex or nested logic that can be simplified (deep ternaries, long boolean chains, etc.)
   - Code duplication within the file
   - Unclear variable/function names
   - Functions that are too long (>30 lines) and should be extracted
   - Dead code or unused imports
   - Any violations of project lint rules (no `let`, no `for…of`, no `continue`, etc.)
   - Missing or incorrect TypeScript types (e.g. `any` that can be narrowed)
   - Inconsistent patterns compared to neighbouring files

   Produce a concise bullet list of every issue found. Do **not** make changes yet.

3. **Plan the refactor**
   For each issue, describe the planned fix in one sentence. Group related changes. Present the plan to the user and wait for approval before proceeding.

4. **Execute the refactor**
   Apply the approved changes using edit tools. Follow these rules:
   - Keep each edit minimal and focused
   - Preserve existing behaviour — no functional changes unless explicitly requested
   - Do **not** add or remove comments unless the user asked
   - After all edits, run Prettier then ESLint on the changed file and fix any errors:
   // turbo
   ```
   npx prettier --write <file>
   ```
   // turbo
   ```
   npx eslint <file>
   ```

5. **Run related tests**
   Locate and run tests related to the changed file:
   - Co-located test file (same name with `.test.ts(x)` suffix)
   - Any test file that imports from the changed file
   // turbo
   ```
   npx vitest run --reporter=verbose <test-files>
   ```
   If any test fails, investigate and fix. Re-run until green.
