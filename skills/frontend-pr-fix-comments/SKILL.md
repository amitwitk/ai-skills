---
name: pr-fix-comments
description: Automates addressing code review comments in a GitLab Merge Request (MR). Fetches comments using `glab` CLI, analyzes them for technical validity, designs refactoring solutions, and prepares pushback responses where necessary.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "fix the comments in PR #123" or "address MR feedback"
- User asks "look at the review feedback" or "process GitLab comments"
- MR has review comments that need to be addressed
- User requests help resolving code review discussions
- User wants to analyze reviewer feedback and plan fixes

## RELATED SKILLS

| Skill | When to Use |
|-------|-------------|
| `test-architect` | If a fix requires new or updated tests |
| `styling-specialist` | If a comment relates to styling violations |
| `component-builder` | If a comment requires creating or restructuring a component |

{{include:fragments/related-skills-usage.md}}

## INSTRUCTIONS

{{include:fragments/plan-then-execute.md}}

### Step 1: Data Acquisition (Understand)

#### Authentication Check

```bash
glab auth status
```

#### Fetch Comments

`glab mr view --comments` truncates output and includes system notes — avoid it. Use the API:

{{include:fragments/glab-project-detection.md}}

```bash
glab api --paginate --output ndjson \
  "projects/$PROJECT_PATH/merge_requests/<MR_ID>/notes" | \
  jq -r 'select(.system==false) | {id, body, file: .position.new_path, line: .position.new_line, created: .created_at}'
```

Key details:
- **`--output ndjson`** is essential for piping to `jq`.
- **`.position.new_path`** / **`.position.new_line`** give the file + line for inline comments.
- **`.position` is `null`** for general (non-inline) comments.
- **`select(.system==false)`** filters out auto-generated notes.
- **Always use `--paginate`** — MRs with many comments span multiple pages.

#### Gotchas

- `glab mr note list` is unreliable. Prefer the `glab api` approach.
- Always detect the project path dynamically — never hardcode it.

### Step 2: Context Gathering

For each comment with a file/line reference:

- Read the referenced file and surrounding lines to understand the code context.
- Run `git diff main...HEAD -- <file>` to understand what changed and **why**.
- Run `git show main:<old_file_path>` to compare with pre-refactor versions if types/interfaces were moved.
- **Check consumer impact:** Before moving or copying a component, `grep` for all import sites to decide move vs copy.

### Step 3: Cognitive Analysis & Categorization

Categorize each comment:

| Category | Description | Typical Outcome |
| :--- | :--- | :--- |
| `Bug` | Points out a functional defect | Code fix |
| `Refactor` | Suggests structural improvement | Code change |
| `Move/Extract` | "extract this into a component", "move this here" | Structural code change |
| `Stylistic` | Naming, formatting, code style | Minor code change |
| `Performance` | Suggests a performance improvement | Code change or pushback |
| `Validation` | "check if X is correct", "verify this still works" | Investigation, no code change |
| `Question` | Asks "why?" or seeks understanding | Reply on MR |

For every comment, explicitly state the **intent** of the reviewer.

#### Clarification Protocol

- If a comment is **<= 10 words AND lacks a clear action verb**, flag it for clarification.
- Present **all ambiguous comments in a single batch question** to the user (not one at a time).
- Do NOT guess the reviewer's intent on ambiguous comments — ask first.

### Step 4: Scope Assessment

For each comment, determine:

- Does it affect only new code, or also existing code?
- If moving/copying: is the component used outside the current feature? (grep imports first)
- What's the blast radius — how many files will this touch?
- **Group comments by file** — batch edits to the same file together.

### Step 5: Design Phase (Plan)

Generate this table **before writing any code**. Present it to the user for approval.

| # | Reviewer | File:Line | Comment Summary | Category | Fix Design / Pattern | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| c1 | @jdoe | `utils.ts:45` | "Method is too long" | Refactor | Extract logic to `processPayload()` | Code Change |
| c2 | @asmith | `config.ts:163` | "check if its needed" | Validation | Investigate usage, reply on MR | Validation |
| c3 | @asmith | `types.ts:51` | "Validate types match" | Validation | Compare old vs new, pushback if correct | Pushback |
| c4 | @jdoe | `Form.tsx:83` | "add a map" | Refactor | Create `stepToComponent` map | Code Change |
| c5 | @asmith | — | "here as well" | — | <= 10 words, no clear action | Clarification Needed |

**Status values:**
- `Code Change` — a fix will be implemented
- `Validation` — investigation only, reply on MR with findings
- `Pushback` — draft a justification reply on MR
- `Clarification Needed` — blocked, ask user before proceeding

**Fix ordering:** Comments that extract/move code should be done **before** comments that modify the same area.

**Wait for explicit approval** before implementing any fixes.

### Step 6: Implementation (Execute)

#### Fix Execution

- Apply fixes **sequentially, file by file**, following the approved design table order.
- After extracting/moving code:
  - Remove unused imports and destructured variables from the source file.
  - Check if the old file/export is now dead code (grep for remaining imports).
  - Flag dead files for deletion (present to user for approval).
- After each fix, check for syntax and type errors before moving on.

#### Verification

{{include:fragments/verify-work.md}}

#### Safety Rules

- **Never** apply destructive refactors (deleting large blocks, removing exports used elsewhere) without explicit approval in the Design Table.
- **Never** delete files automatically — flag them and let the user confirm.

### Step 7: Closing the Loop

#### Replying to Comments on GitLab

For `Validation` and `Pushback` outcomes, reply directly on the MR:

```bash
# Find the discussion ID for a note
glab api --paginate --output ndjson \
  "projects/$PROJECT_PATH/merge_requests/<MR_ID>/discussions" | \
  jq -r 'select(.notes[]?.id == <NOTE_ID>) | .id'

# Reply to that discussion thread
glab api -X POST \
  "projects/$PROJECT_PATH/merge_requests/<MR_ID>/discussions/<DISCUSSION_ID>/notes" \
  -f 'body=Your reply here'
```

#### Resolving Discussions

After a fix is implemented or a reply is posted:

```bash
glab api -X PUT \
  "projects/$PROJECT_PATH/merge_requests/<MR_ID>/discussions/<DISCUSSION_ID>" \
  -f 'resolved=true'
```

**When to resolve:**
- `Code Change` — after fix is implemented and verified
- `Validation` / `Pushback` — after reply is posted
- `Clarification Needed` — do NOT resolve; leave open

**Always confirm with the user** before resolving — present the list first.

#### Final Summary

- List of changes (files modified, created, flagged for deletion)
- Resolve table showing which discussions were resolved and which remain open
- Offer to commit: `git add <specific-files> && git commit -m "chore: address reviewer feedback for MR #<iid>"`

## CRITICAL RULES

- **No hardcoded project paths:** Always detect from git remote using the GitLab project detection pattern.
- **Design table before code:** Never write fixes without presenting the design table and getting approval.
- **Batch clarifications:** Ask all ambiguous-comment questions in one message, not one at a time.
- **Compare before changing:** Always diff against the base branch before deciding if a change is valid.
- **Consumer check:** Before any move/copy/delete, grep for all import sites to understand impact.
- **Tone:** Maintain a collaborative, non-defensive tone in pushback suggestions.
- **Atomic commits:** Commit fixes in small batches related to specific comments.
- **No destructive actions without approval:** Flag file deletions and large refactors for user confirmation.

## REQUIRED TOOLS

- `glab` (GitLab CLI) — authenticated against the target GitLab instance
- `git` — with access to the local repository and the base branch
- `jq` — for parsing `glab api` ndjson output
