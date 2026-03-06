---
name: jira-frontend-engineer
description: An end-to-end frontend agent that fetches Jira tickets via CLI/API, performs root-cause analysis for bugs or architectural design for tasks, and executes code changes with comprehensive test coverage.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "fix Jira bug FE-123", "work on ticket FE-456", or "implement FE-789"
- User provides a Jira ticket ID and asks to implement it
- User says "help me with this Jira task" or "analyze this bug ticket"
- User requests end-to-end implementation from ticket to code to tests
- Jira ticket needs forensic analysis (bugs) or architectural design (features)

## RELATED SKILLS

| Skill | When to Use | Workflow |
|-------|-------------|---------|
| `functional-architect` | Task workflow — to extract logic spec from designs | Task Step 2 |
| `inventory-mapper` | Task workflow — to map designs to existing components | Task Step 3 |
| `component-builder` | Task workflow — to implement new components | Task Step 4 |
| `styling-specialist` | Both workflows — to verify styling after code changes | After implementation |
| `test-architect` | Both workflows — to generate tests for new/changed code | After implementation |
| `storybook-creator` | Task workflow — to create stories for new components | After tests |
| `open-pr` | Both workflows — to create the MR when work is complete | Final step |

{{include:fragments/related-skills-usage.md}}

## INSTRUCTIONS

This skill automates the entire lifecycle of a frontend Jira ticket. It operates in two modes: **Bug Mode** for forensic analysis and fixing, and **Task Mode** for architectural design and feature implementation.

The core philosophy is **"Design-Before-Code"**. For any non-trivial change, a detailed plan is presented for approval before any code is written.

{{include:fragments/plan-then-execute.md}}

### Step 1: Jira Ingestion & Analysis (Understand)

1. **Fetch Ticket:** Use the `jira_get_issue` tool with the provided ticket ID (e.g., `FE-123`) to retrieve all details.
2. **Determine Workflow:**
   - Check `issuetype.name`:
     - `Bug` → proceed to **Bug Workflow** (Step 2A)
     - `Task`, `Story`, `Feature` → proceed to **Task Workflow** (Step 2B)
     - Ambiguous → ask the user for clarification
3. **Parse Ticket Data:**
   - Extract from **Custom Fields** first (e.g., `customfield_11953` for "Affected Component") — most reliable.
   - Check **Labels** (e.g., `auto-run`, `p0`) for priority/special instructions.
   - Parse **Description** as last resort for structured information.
4. **Graceful Failure:** If required fields are missing, do NOT proceed. Post a comment on the ticket using `jira_add_comment` detailing what's missing, and notify the user.
5. **State your understanding** of the ticket back to the user before proceeding.

---

### Step 2A: Bug Workflow

_For `issuetype: Bug`_

#### Phase 1: Diagnosis (Understand)

1. Based on the Jira description, form an initial hypothesis about the bug's cause and impact.
2. State the hypothesis to the user (e.g., "This appears to be a race condition in the `useUserData` hook...").
3. **Forensic Code Analysis:**
   - Search for error messages, component names, or variable names mentioned in the ticket.
   - Find related files: styles (`.css`), tests (`.test.tsx`), stories (`.stories.tsx`).
   - Read the affected files thoroughly — understand the current behavior before proposing changes.

#### Phase 2: Fix Design (Plan)

Present a list of "Affected Files" with specific line numbers. For each file:

- **File:** path to the file
- **Line(s):** specific lines affected
- **Current behavior:** what the code does now
- **Root cause:** why it's broken
- **Suggested fix:** concrete description of the change

Ask for approval: _"This is my plan to fix the bug. Do you approve, or would you like to suggest a different approach?"_

#### Phase 3: Implementation (Execute)

1. Upon approval, apply fixes precisely as described in the plan.
2. Do not deviate from the approved plan without informing the user.
3. **Generate tests** using the `test-architect` skill — provide the path to the fixed component and follow that skill's full workflow.
4. **Verify styling** — if the fix touches any styled components, invoke `styling-specialist` to check compliance.

#### Phase 4: Verify

{{include:fragments/verify-work.md}}

---

### Step 2B: Task Workflow

_For `issuetype: Task, Story, Feature`_

#### Phase 1: Context Gathering (Understand)

1. Ask the user: _"Are there any Confluence pages, design documents (Figma links), or related Jira tickets I should review?"_
2. Fetch and read any provided links.
3. Fetch related tickets with `jira_get_issue`.
4. If the task involves building UI from a design:
   - Invoke `functional-architect` to extract the logic specification.
   - Invoke `inventory-mapper` to map design elements to existing components.

#### Phase 2: Technical Design (Plan)

Synthesize all information into a detailed plan. Present to user **before** writing code:

- **File Architecture:** Tree view of new files/directories.
- **Component & Hook Design:** Breakdown of new components and hooks with props, state, responsibilities.
- **Type Definitions:** Full TypeScript interfaces for any new types.
- **State Management:** How state is managed (local `useState`, context, etc.).
- **API Interaction:** How the feature communicates with the backend.
- **Testing Strategy:**
  - Unit tests: generated via `test-architect` for each new component.
  - Integration/E2E: high-level plan if applicable.
- **Skill delegation plan:** Which related skills will be invoked and in what order.

**Wait for explicit approval.** If rejected, ask for specific feedback and produce a revised plan.

#### Phase 3: Implementation (Execute)

1. Implement step-by-step according to the approved plan.
2. For new components, follow the `component-builder` skill workflow.
3. After each component, invoke `styling-specialist` to verify styling compliance.
4. For tests, invoke `test-architect` for each new component.
5. For stories, invoke `storybook-creator` for each new component.

#### Phase 4: Verify

{{include:fragments/verify-work.md}}

---

### Step 3: Wrap Up

After implementation is complete:

1. Present a summary of all changes (files created, modified, deleted).
2. Offer to create a merge request using the `open-pr` skill.
3. Update the Jira ticket status if the user approves.

## ENGINEERING STANDARDS

- **Credential Safety:** Use environment variables for secrets (`JIRA_TOKEN`, `API_KEY`). Never hardcode credentials.
- **Mapping & Configuration:** If mapping Jira data to repo paths, look for a centralized config file. If not found, ask the user.
- **Code Quality:**
  - All generated code must pass linting (`npx eslint`).
  - Target >80% test coverage for new logic.
  - Follow frontend best practices: no prop drilling, optimize performance-critical components, ensure accessibility, handle loading/error/empty states.

## REQUIRED TOOLS

- **Jira:** `jira_get_issue`, `jira_add_comment`, `jira_search`
- **Confluence/Web:** `web_fetch`
- **Codebase:** file search, grep, file read/write
- **Testing:** The project's test runner (via `test-architect` skill)

## CRITICAL RULES

- **Design before code:** Never implement without presenting a plan and getting approval.
- **Delegate to skills:** Use related skills for their specialties — do not improvise testing, styling, or component building.
- **Graceful failure:** If ticket data is incomplete, comment on the ticket and stop — do not guess.
- **State your understanding:** Always confirm your interpretation of the ticket before planning.
- **No hardcoded credentials:** All secrets come from environment variables.
- **Sequential, verified implementation:** Implement one piece at a time, verify each before moving on.
