### Validate Your Changes

After making any changes to `_ai/` content, run the validation script:

```bash
sh _ai/validate.sh
```

This runs three checks in sequence:
1. **Linter** — validates frontmatter, required fields, target names, include references, fragment rules
2. **Build** — generates target directories (`.gemini/`, `.windsurf/`) from the `_ai/` source
3. **Tests** — runs the automated test suite for the build infrastructure

All three must pass. If any step fails, fix the error and re-run before considering the task complete.

After validation passes, verify the output for at least one target:
- **Skill:** `cat .gemini/skills/<name>/SKILL.md` — confirm content is correct and `{{SKILLS_DIR}}` was resolved
- **Workflow:** check `.gemini/commands/<name>.toml` or `.windsurf/workflows/<name>.md`
- **Fragment:** check a skill that includes it — confirm the updated content appears inline
- **Content:** check the output path in the target directory (e.g., `.windsurf/rules/<name>.md`)
