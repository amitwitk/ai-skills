---
name: frontend-pr-reviewer
description: Automates GitLab PR comment resolution by using glab to fetch feedback, analyzing code against frontend best practices, and designing architectural fixes or technical pushbacks.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "review this PR", "review MR #123", or "check this merge request"
- User asks "what do you think of these changes?"
- User requests a code review before submitting
- User wants to validate code against frontend best practices
- Before creating a PR/MR to catch issues early

## RELATED SKILLS

| Skill | When to Use |
|-------|-------------|
| `styling-specialist` | If review finds styling violations — reference the specific rules |
| `test-architect` | If review finds missing test coverage — flag it as a review comment |
| `pr-fix-comments` | After this skill — if the user wants to address the feedback programmatically |

{{include:fragments/related-skills-usage.md}}

## INSTRUCTIONS

{{include:fragments/plan-then-execute.md}}

### Step 1: Identify the Target (Understand)

1. Ask the user for the **MR ID** of the Merge Request to review.
2. Acknowledge the request and state that you will begin by fetching the changes.

### Step 2: Fetch and Analyze Changes

1. Execute `glab mr diff <MR_ID>` to get the full diff.
2. **Thoroughly review the diff based on these Frontend Pillars:**

#### A. External Best Practices Validation

1. **Identify Core Pattern:** From the diff, identify the primary pattern being implemented:
   - A new function or algorithm
   - A new React hook
   - A new component layout
   - A key library/API introduction
2. **Formulate Search Query:** Create a targeted query (e.g., `"react custom hook dependency management best practices"`).
3. **Search and Synthesize:** Use web search to find 2-3 authoritative sources (MDN, web.dev, official docs). Synthesize key best practices.
4. **Compare and Suggest:** Compare the MR code against best practices. Formulate suggestions for deviations.

#### B. Internal Pillars

- **Architectural Cleanliness:** Is logic correctly separated into Hooks (logic), Components (UI), and Utils (pure functions)? Is there prop drilling (>3 levels)?
- **State & Sync:** Are there redundant `useEffects`? Is state derived from props where possible?
- **Performance:** Missing `useMemo`/`useCallback` on heavy operations? Large libraries imported unnecessarily?
- **UX & Resilience:** Loading, Error, and Empty states handled for all data-fetching logic?
- **Accessibility:** Semantic HTML? Interactive elements keyboard-accessible?
- **Design Tokens:** Styles using project tokens instead of hardcoded hex/pixel values? (Reference `styling-specialist` rules.)
- **Test Coverage:** New logic without unit tests? Tests that only check "if it renders" without checking "how it behaves"?

### Step 3: Formulate and Present Suggestions (Plan)

For each potential improvement:
- **Identify the target line by its content**, not by a calculated number.
- Present all suggestions in a clear list with:
  - Summary of the suggestion
  - Target file path
  - Exact content of the code line to anchor the comment to
  - Severity: **Critical** (must fix), **Major** (should fix), **Minor** (nice to have)

**Wait for user approval** on which suggestions to post.

### Step 4: Post Approved Comments (Execute)

For each approved suggestion:

1. **Find the correct line number** autonomously:
   ```bash
   git show <head_sha>:<file_path> | grep -n "<target_content>"
   ```

2. **Fetch MR SHAs:**

{{include:fragments/glab-project-detection.md}}

   ```bash
   glab api "projects/$PROJECT_PATH/merge_requests/<MR_ID>"
   ```
   Extract `base_sha`, `head_sha`, and `start_sha` from the `diff_refs` object.

3. **Post each comment** one at a time:
   ```bash
   glab api "projects/$PROJECT_PATH/merge_requests/<MR_ID>/discussions" \
     -X POST -H "Content-Type: application/json" \
     --input <(python3 -c "
   import json
   body = '''Your comment body here, Markdown is supported'''
   position = {
       'base_sha': '<base_sha>',
       'start_sha': '<start_sha>',
       'head_sha': '<head_sha>',
       'old_path': '<file_path>',
       'new_path': '<file_path>',
       'position_type': 'text',
       'new_line': <line_number>
   }
   print(json.dumps({'body': body, 'position': position}))
   ")
   ```

4. **Verify each comment posted successfully** before moving to the next.

## IMPORTANT CONSIDERATIONS

- **Authentication:** This skill assumes `glab` is already authenticated.
- **Valid Lines:** GitLab API only allows comments on lines **added or modified** in the diff. If a chosen line is unchanged, the API returns `400 Bad Request`. Always verify the target line is part of the diff.
- **Error Handling:** `500 Internal Server Error` → transient, retry once. `400 Bad Request` → wrong line number or file path, re-check.
- **Never hardcode project paths:** Always detect the project path dynamically from the git remote.

## CRITICAL RULES

- **Plan before posting:** Present all suggestions to the user and get explicit approval before posting any comments.
- **No hardcoded project paths:** Use dynamic project detection from git remote.
- **Severity classification:** Every suggestion must have a severity level to help the user prioritize.
- **One comment at a time:** Post comments sequentially to handle errors gracefully.
- **Content-based line identification:** Find lines by their content, not by counting line numbers in the diff.
