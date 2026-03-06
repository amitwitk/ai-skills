---
name: open-pr
description: Creates a GitLab Merge Request with specified changes, including branching, committing, and verifying test coverage.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "create a PR", "open a merge request", or "submit these changes"
- User asks "create MR for these changes" or "push this to GitLab"
- Work is complete and ready to be submitted for review
- User requests help with branching and committing specific files
- User wants to ensure test coverage before creating the MR

## RELATED SKILLS

| Skill | When to Use |
|-------|-------------|
| `test-architect` | Before creating the MR — verify test coverage for new logic |
| `pr-reviewer` | After creating the MR — self-review before requesting human review |

{{include:fragments/related-skills-usage.md}}

## INSTRUCTIONS

{{include:fragments/plan-then-execute.md}}

### Step 1: Analyze Changes (Understand)

1. Run `git status --porcelain` to identify all changed files (staged, unstaged, untracked).
2. Run `git diff --stat` to understand the scope of changes.
3. Present the full list of changed files to the user.

### Step 2: Clarify Scope (Plan)

1. Ask the user:
   - **Which files** should be included in the MR? (Or "all"?)
   - **Which files** should be explicitly excluded?
   - **Branch name** for the new branch (e.g., `AVA-12345-my-feature`)
   - **Base branch** to branch from (e.g., `main`, `develop`)
2. **Check test coverage:**
   - Analyze the diff of included files.
   - Identify new logic (functions, components, hooks) without corresponding test files.
   - If new logic lacks tests, warn the user: _"The changes in `<file>` introduce new logic without test coverage. Should I generate tests using `test-architect`, or proceed without?"_
3. **Suggest title & description:**
   - Based on the diff, generate a suggested MR title and description.
   - The title should be concise and describe the change (often derived from the branch name).
   - Present for user confirmation or editing.

**Wait for approval** on the scope, title, and description before executing.

### Step 3: Create the MR (Execute)

Execute these steps in order:

1. **Stash excluded changes** (if any):
   ```bash
   git stash push -- <files_to_exclude>
   ```
2. **Prepare the branch:**
   ```bash
   git checkout <base_branch>
   git pull
   git checkout -b <new_branch_name>
   ```
3. **Stage and commit:**
   ```bash
   git checkout <source_branch> -- <files_to_include>
   git add <files_to_include>
   git commit -m "<approved_title>" -m "<approved_description>"
   ```
4. **Push:**
   ```bash
   git push -u origin <new_branch_name>
   ```
5. **Create the MR:**
   ```bash
   glab mr create --title "<title>" --body "<description>" --target-branch "main"
   ```

### Step 4: Finalize (Verify)

1. Confirm the MR was created and provide the URL to the user.
2. Return to the original branch the user was on.
3. Restore any stashed changes.
4. Suggest next steps: _"The MR is ready. Would you like me to run a self-review using `pr-reviewer`?"_

## CRITICAL RULES

- **Clarify before executing:** Always confirm which files, branch name, and MR title before running any git commands.
- **Test coverage check:** Always check for missing tests before creating the MR. Offer to generate them.
- **No force push:** Never use `git push --force`.
- **No `git add .`:** Always add specific files by name to avoid accidentally including sensitive files.
- **Restore state:** Always return to the user's original branch and restore stashed changes after creating the MR.
- **Present the URL:** Always provide the MR URL when done.
