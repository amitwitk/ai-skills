### Verify Your Work

After **all** code changes are complete, run this verification sequence:

1. **Format:** `npx prettier --write <modified-files>`
2. **Lint:** `npx eslint <modified-files>` — fix any errors before proceeding
3. **Type-check:** If TypeScript files were changed, verify there are no type errors in the affected files.
4. **Tests:** If test files exist for the modified components, run them and confirm they pass.
5. **Self-review:** Re-read each modified file and check:
   - No hardcoded values that should be tokens/variables
   - No unused imports or dead code introduced
   - No accidental removal of existing functionality

If any step fails, fix the issue and re-run from that step. Do not consider the task complete until all checks pass.
