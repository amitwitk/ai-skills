### Plan-Then-Execute Protocol

Before writing any code, follow this mandatory protocol:

#### Phase 1: Understand
- Read all relevant files and context before forming a plan.
- Identify unknowns — if requirements are ambiguous, ask the user for clarification before proceeding.
- State your understanding of the task back to the user in 2-3 sentences.

#### Phase 2: Plan
- Produce a concrete, step-by-step plan listing:
  - **Files to create or modify** (with paths)
  - **What changes** each file will receive (brief description)
  - **Dependencies** — what must happen first (e.g., "create the hook before the component that uses it")
  - **Risks** — anything that could break existing behavior
- Present the plan to the user and **wait for explicit approval** before writing any code.

#### Phase 3: Execute
- Implement changes **sequentially**, following the approved plan.
- After each file change, verify it compiles / has no syntax errors before moving to the next.
- Do not deviate from the approved plan without informing the user.

#### Phase 4: Verify
- Run all relevant verification steps (tests, lint, type-check) after implementation.
- Review your own output against the original requirements — does it fully satisfy them?
- Present a summary of what was done and any remaining items.
