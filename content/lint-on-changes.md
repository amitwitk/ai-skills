---
targets: [windsurf]
output: rules/lint-on-changes.md
trigger: model_decision
description: Run ESLint and Prettier on all newly added or modified files after making code changes and fix any errors found.
---

# Lint & Format After Code Changes

After writing or modifying any `.ts` or `.tsx` file in the `client/` directory, **always** run both Prettier and ESLint on the changed files before considering the task complete.

## Steps

1. Collect the list of files you have created or edited during the current task.
2. Run: `npx prettier --write <file1> <file2> ...` from the `client/` working directory to auto-format.
3. Run: `npx eslint <file1> <file2> ...` from the `client/` working directory to check lint rules.
4. If there are **lint errors**, fix them immediately and re-run both commands to confirm they are resolved.
5. If there are only **warnings**, note them to the user but do not block on them unless the user asks.

## Important

- Do NOT skip this step even if the code compiles and tests pass — lint and formatting rules enforce project conventions beyond type correctness.
- Always run Prettier **before** ESLint, since Prettier may reformat code that ESLint then needs to validate.
- Common lint rules in this project that catch AI-generated code:
  - `no-restricted-syntax` — no `for...of` loops; use array methods (`map`, `filter`, `reduce`, `forEach`).
  - `no-continue` — no `continue` statements; restructure with `filter` or early returns.
  - `custom-rules/no-let` — no `let`; use `const` with immutable patterns (spread, reduce).
  - `react/jsx-no-useless-fragment` — no `<>{single child}</>` fragments; use the child directly or wrap in `<span>`.
  - `import/no-extraneous-dependencies` — every imported package must be in `package.json` dependencies.
- **No comments**: Do NOT write comments in code files. No inline comments, no block comments, no section dividers. The code should be self-documenting through clear naming and structure.
