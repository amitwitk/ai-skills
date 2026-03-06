---
description: General refactoring checklist for client-side TypeScript/React code
targets: [windsurf, gemini]
---

# Refactoring Checklist

Follow these steps when refactoring existing code in `client/`.

## 1. Gather Refactor Requirements

**Ask the user** the following before starting:

1. **Refactor keys** — What should this refactor focus on? Examples:
   - Code cleanup / readability
   - Extract shared abstractions (hooks, types, config objects)
   - Modernize patterns (replace class components, adopt new conventions)
   - Performance improvements
   - Split monolithic files into modular structure (`types.ts` → `hooks.ts` → `components.tsx` → `Entry.tsx`)
2. **Side-by-side refactor?** — Should the old and new code coexist behind a **feature flag**?
   - If **yes** → follow the [Side-by-Side Strategy](#side-by-side-strategy) below.
   - If **no** → refactor in-place.

## 2. Understand Before Changing

- Read the file(s) being refactored and their direct dependents (importers).
- Identify the public API surface — exported types, components, hooks, constants.
- Check for co-located tests (`*.test.ts` / `*.test.tsx`).
- **Map every edge case and conditional branch** in the old code — document them. These MUST be preserved in the new code.

## 3. Plan the Refactor

- List what is changing: renames, moves, signature changes, new abstractions.
- Prefer small, incremental edits over large rewrites.
- For each edge case found in step 2, note where it will live in the new code.
- Keep the public API backward-compatible when possible; update dependents otherwise.

## 4. Side-by-Side Strategy

If the user chose side-by-side mode:

1. **Add a feature flag** — Register a new flag in the `FeatureFlags` enum (e.g., `FeatureFlags.MyFeatureV2`). Follow the existing pattern in the codebase for adding flags.
2. **Create a Controller component** — This is a thin wrapper that reads the flag and renders old or new:
   ```tsx
   const MyFeatureController: React.FC = () => {
     const { featureFlags } = useAvContext();
     return featureFlags[FeatureFlags.MyFeatureV2]
       ? <MyFeatureV2 />
       : <MyFeatureLegacy />;
   };
   ```
3. **Keep the old code untouched** — The legacy component stays as-is. All new work goes in a new directory (e.g., `MyFeatureV2/`).
4. **Update the route/parent** to render the Controller instead of the old component.
5. The V2 directory should follow the modular pattern: `types.ts` → `hooks.ts` → `components.tsx` → `Entry.tsx` → `index.ts`.

## 5. Apply Changes — Code Cleanup Rules

The refactored code must be **cleaner** than the original while **preserving all functionality and edge cases**.

### Structure
- **Imports**: Keep at the top of the file. Group: external → internal → relative.
- **Types**: Move shared types to a `types.ts` file. Use `type` imports where possible.
- **Hooks**: Keep hooks in `hooks.ts` with no JSX. One concern per hook.
- **Components**: Keep presentational components in `components.tsx`. Use `React.FC` or explicit return types.
- **Constants**: Extract magic numbers/strings to named constants.
- **No dead code**: Remove unused imports, variables, and functions.

### Functionality Preservation
- **Every conditional branch** from the old code must have an equivalent in the new code or an explicit justification for removal.
- **Every error handler** must be preserved or improved — never silently drop error handling.
- **Every edge case** (null checks, empty arrays, loading states, permission gates) must be accounted for.
- If unsure whether something is an edge case or dead code, **keep it** and ask the user.

## 6. Follow Project Conventions

- **Flexbox**: Use `flex` object from `@fabric-ui/theme` — never raw `display: 'flex'`.
- **Colors**: Always use theme callbacks `theme => theme.palette.colors.*` — no hex values.
- **Typography**: Only `h1`–`h8` variants. Body text uses `<Box component="span">` or `<span>`.
- **No `let`**: Use `const` with immutable patterns (spread, reduce, map).
- **No `for...of`**: Use array methods (`map`, `filter`, `reduce`, `forEach`).
- **No `continue`**: Restructure with `filter` or guard clauses.
- **No useless fragments**: `<>{child}</>` → use `child` directly or wrap in `<span>`.

## 7. Format & Lint

// turbo
Run Prettier on all changed files:
```bash
npx prettier --write <file1> <file2> ...
```

// turbo
Then run ESLint:
```bash
npx eslint <file1> <file2> ...
```

Fix any errors before proceeding.

## 8. Update Tests

- Run existing tests to confirm nothing is broken:
```bash
npx vitest run --reporter=verbose <test-file>
```
- Update test imports/mocks if the refactor changed module boundaries.
- Add tests for any new logic (hooks, utilities).
- If side-by-side: add tests for the new V2 components **and** verify old tests still pass.
- Never delete or weaken existing tests without explicit direction.

## 9. Verify

// turbo
Run the full test suite for affected modules:
```bash
npx vitest run --reporter=verbose <directory>
```

- Confirm zero test failures and zero lint errors.
- Summarize what changed to the user, including:
  - Which refactor keys were addressed
  - Whether side-by-side mode was used (and which feature flag)
  - Edge cases that were preserved
  - Any edge cases that were intentionally removed (with justification)
