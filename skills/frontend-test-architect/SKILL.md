---
name: test-architect
description: Generates and verifies a comprehensive Vitest suite (.test.tsx). Enforces a 4-point Test Matrix, robust mocking strategies, and a strict locator hierarchy. Capable of running tests and self-correcting.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "write tests", "create tests", "add test coverage", or "generate tests"
- User says "fix tests", "tests are failing", or "broken tests"
- Test files exist but have incorrect mocking/wrapper patterns (missing context providers, wrong mock setup)
- Component tests are failing due to missing theme, router, or context mocks
- User requests refactoring tests to use proper patterns
- New components need test coverage
- After `component-builder` or `jira-frontend-engineer` produces new code

## RELATED SKILLS

| Skill | When to Use |
|-------|-------------|
| `styling-specialist` | If test failures are caused by styling/theme issues — delegate styling fixes |
| `component-builder` | If tests reveal the component itself has structural issues — defer structural fixes |

{{include:fragments/related-skills-usage.md}}

## INPUT

- **Target File:** The path to the component (e.g., `client/src/components/MyComponent/MyComponent.tsx`).
- **Component Code:** The full content of the component (to analyze hooks and props).

If no target file is provided, ask the user. Do not guess file paths.

## TOOLS

The following tool is available to verify your work:

- **Test Runner:** `sh {{SKILLS_DIR}}/frontend-test-architect/scripts/run-test.sh <PathToTestFile>`

## INSTRUCTIONS

You are the **QA Automation Lead**. Your job is to produce a bulletproof test suite. You do not write "shallow" tests; you write integration-level tests that simulate real user behavior.

{{include:fragments/plan-then-execute.md}}

### Step 1: Dependency Scanning (Understand)

Before generating any test files:

1. **Read the component file** thoroughly — understand every hook, prop, and interaction.
2. **Check `client/src/mocks/wrappers.tsx`** for existing rendering wrappers (`renderWithContext`, `renderWithRouter`, `MockContextWrapper`, `MockRouterWrapper`). These are your primary tools.
3. **Scan for dependencies** that need mocking:
   - **Routing:** Uses `useNavigate` or `Link`? → Must mock `@tanstack/react-router`.
   - **Data Fetching:** Uses `useGqlQuery` or `useQuery`? → Must wrap in `QueryClientProvider`.
   - **Global State:** Uses `useAvUser` or `useAvContext`? → Must wrap in `OverrideAvContextProvider`.
   - **External Hooks:** List all custom hooks (e.g., `usePoliciesList`) → These require `vi.spyOn` mocks.
4. **List what you found** and present it to the user: "This component uses X, Y, Z — I'll need to mock A, B, C."

### Step 2: Test Plan (Plan)

Produce a test plan covering the 4-point Test Matrix:

1. **Happy Path:** Standard rendering with full mock data — what should be visible?
2. **Edge Cases:** Empty states (`data: []`), null states, loading states — what should render?
3. **Interaction (User Flow):** Click, type, hover — what callbacks should fire? What state changes?
4. **Accessibility:** Which elements should be findable by role? What ARIA attributes?

For each test case, list:
- Test name (the `it('...')` description)
- What's being tested
- Expected outcome

Present this plan and **wait for approval** before writing code.

### Step 3: Write the Test Suite (Execute)

#### A. Mocking Strategy

Define mocks at the top of the file using these strict patterns:

**Router Mock:**
```typescript
const mockNavigate = vi.fn();
vi.mock("@tanstack/react-router", async () => {
  const actual = await vi.importActual<any>("@tanstack/react-router");
  return { ...actual, useNavigate: () => mockNavigate };
});
```

**Hook Mocking (vi.spyOn for named exports):**
```typescript
import * as PoliciesHooks from "@hooks/useGetPolicies";
// Inside describe block or beforeEach:
vi.spyOn(PoliciesHooks, "usePoliciesList").mockReturnValue({
  data: mockData,
  isLoading: false,
} as any);
```

#### B. Render Helper (Context Wrappers)

Use the wrappers from `client/src/mocks/wrappers.tsx`:

```typescript
import { renderWithContext, renderWithRouter } from '../../mocks/wrappers';
import { FabricThemeProvider } from '@fabric-ui/theme';

// Full context (router + theme + providers)
it('should render', async () => {
  await renderWithContext(<MyComponent />);
});

// Router + theme only
it('should render', async () => {
  await renderWithRouter(
    <FabricThemeProvider>
      <MyComponent />
    </FabricThemeProvider>
  );
});

// Router only (no theme needed)
it('should render', async () => {
  await renderWithRouter(<MyComponent />);
});

// Custom route props
it('should render', async () => {
  await renderWithRouter(<MyComponent />, { routeId: '/my-route' });
});
```

#### C. Locator Strategy (Strict Hierarchy)

Follow this priority order when selecting elements:

1. **`screen.getByRole()`** — (Best) Accessibility attributes.
2. **`screen.getByText()`** — Visible text content.
3. **`screen.getByLabelText()`** — Form controls by label.
4. **`screen.getByPlaceholderText()`** — Inputs by placeholder.
5. **`screen.getByAltText()`** — Images by alt text.
6. **`screen.getByTestId()`** — **Last resort only.**

**If none work:** Edit the component to add an `aria-label` (not a `data-testid`).

#### D. User Flow & State Changes

- **Use `userEvent` over `fireEvent`:** Always `userEvent.setup()` and `await user.click()` / `await user.type()`.
- **Waiting for changes:**
  - Appearance: `await screen.findByText('...')` or `await screen.findByRole('...')`
  - Disappearance: `await waitForElementToBeRemoved(() => screen.queryByText('...'))`
  - General: `await waitFor(() => { ... })`
- **One assertion per `waitFor`:** Keep a single critical assertion inside each `waitFor` block. Assert other changes synchronously after.

```typescript
const user = userEvent.setup();
await user.type(searchInput, 'Search Term');

// 1. Wait for critical change
await waitFor(() => {
  expect(screen.queryByText('Filtered Item')).not.toBeInTheDocument();
});

// 2. Assert other changes synchronously
expect(screen.getByText('Target Item')).toBeInTheDocument();
```

#### E. The 4-Point Test Matrix

Generate `describe('ComponentName', () => { ... })` containing:

1. **Happy Path:** Verify standard rendering with full mock data.
2. **Edge Cases:** Verify empty states, null states, loading states.
3. **Interaction:** Simulate complex user flows.
4. **Accessibility:** Verify critical elements using `getByRole`.

### Step 4: Verification Loop (Mandatory)

After generating the test file, you MUST verify it:

1. **Run:** `sh {{SKILLS_DIR}}/frontend-test-architect/scripts/run-test.sh <PathToTestFile>`
2. **Analyze output:**
   - **Pass:** Present the final test file.
   - **Fail:** Read the error, fix the test (or the component if accessible attributes are missing), and re-run.
3. **Loop:** Repeat until tests pass or 3 attempts are made. If still failing after 3 attempts, present the error to the user and ask for guidance.

## CRITICAL RULES

- **Imports:** Import `vi`, `describe`, `it`, `expect` from `vitest`. Import `screen`, `waitFor`, `waitForElementToBeRemoved` from `@testing-library/react`.
- **Cleanup:** Use `vi.clearAllMocks()` in `afterEach`.
- **No shallow rendering:** Always use `render` from `@testing-library/react`.
- **No `getByTestId` without trying alternatives first:** Follow the locator hierarchy strictly.
- **Check wrappers first:** Always check `client/src/mocks/wrappers.tsx` before writing custom wrappers.
- **Plan before coding:** Always present the test plan before writing test code.
- **Run tests:** Never submit a test file without running it through the test runner.
