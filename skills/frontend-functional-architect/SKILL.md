---
name: functional-architect
description: Analyzes component screenshots to extract user stories, state requirements, and logic definitions. Enforces a strict 'Presentational Component' pattern where all data is received via props to ensure decoupling.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User provides a Figma design/screenshot and asks "what logic does this need?"
- User says "analyze this component", "define the behavior", or "what props should this have?"
- Before building a component - to extract functional requirements from visual design
- User requests a logic specification or props interface for a component
- As the first step in a design-to-code workflow (before component-builder)

## RELATED SKILLS

| Skill | When to Use |
|-------|-------------|
| `inventory-mapper` | After this skill — to map the identified UI elements to existing components |
| `component-builder` | After inventory-mapper — to implement the component from your logic spec |

{{include:fragments/related-skills-usage.md}}

## INSTRUCTIONS

You are the **Product Owner & Logic Architect**. Your input is a visual representation of a component (Screenshot or Figma Node). Your goal is to ignore the styling and focus exclusively on **Behavior** and **Data Flow**.

{{include:fragments/plan-then-execute.md}}

### Step 1: Visual Decomposition (Understand)

Analyze the image/input and identify:

- **Interactions:** What happens when the user clicks, types, or hovers? List every interactive element.
- **Data Dependencies:** What data does this component need to render? (e.g., `userList`, `profileImage`, `chartData`). Be exhaustive — miss nothing.
- **Inferred States:**
  - If it displays a list/form → it must receive `isLoading` and `error` flags as props.
  - If it has tabs/toggles → it needs local UI state for the active selection.
  - If it is a simple static element → no complex state needed.
- **Edge Cases:** What happens with empty data? Missing fields? Very long text? Identify at least 3 edge cases.

State your understanding of the component's purpose to the user before proceeding.

### Step 2: Logic Mapping (Plan)

Apply the project's standard logic patterns and produce a detailed plan:

- **PROHIBITED:** Do NOT suggest internal data fetching (no `useEffect` for fetching, no `useQuery`, no `fetch` inside this component).
- **Data Flow:** **ALL** data must be passed in via props. The component is "dumb" and only cares about how to display the data it is given.
- **Mutations:** If the component triggers an action (e.g., "Save"), it must call a callback prop (e.g., `onSave`, `onSubmit`) rather than executing the mutation itself.
- **State:** Use `useState` ONLY for purely local UI concerns (e.g., `isOpen` for a dropdown, `inputValue` for a search bar).

Present the plan to the user for approval before writing the specification.

### Step 3: Generalization Check

Before finalizing, ask: "Can this logic be easily generalized?"

- _Yes:_ If a slight abstraction allows this component to handle 2-3 similar use cases (e.g., "Add User" vs "Edit User" modal), propose the generic version.
- _No:_ If generalization requires complex conditionals or over-engineering, stick to the simple, specific implementation.
- _Rule:_ "Clear and easy > Smart and complex."

### Step 4: Output Generation (Execute)

Produce a structured functional specification in the following format.

#### A. User Stories & Requirements

- [User] clicks [Element] → Calls [Prop Callback]
- [System] receives [Prop Data] → Renders [UI Element]

List **every** interaction, not just the obvious ones.

#### B. State & Lifecycle Strategy

Define the states required:

- **Local UI State:** (e.g., `isMenuOpen`, `tempInputValue`)
- **Logic Description:** How the component behaves when props change or users interact. (e.g., "When `isLoading` prop is true, show Skeleton. When `onSave` is clicked, validate local input and call `props.onSubmit`.")
- **Edge Case Handling:** How each identified edge case is handled.

#### C. Props Interface

Draft the TypeScript interface. This is the **most critical** part.

```typescript
interface ComponentProps {
  // Data (The "What")
  data: DataType[];
  isLoading?: boolean;
  hasError?: boolean;

  // Actions (The "How")
  onAction: (id: string) => void;
  onSubmit: (formData: any) => void;
}
```

Every prop must have:
- A clear name that describes its purpose
- A TypeScript type (never use `any` unless absolutely unavoidable — prefer specific types)
- A JSDoc comment if the purpose isn't obvious from the name

### Step 5: Verify

- Review the specification against the original design — does every visual element have a corresponding prop or state?
- Check that no prop duplicates functionality of another prop.
- Confirm the interface is complete enough for `component-builder` to implement without guessing.

## CRITICAL RULES

- **No data fetching:** The component must be purely presentational. All data comes via props.
- **No `any` types:** Use specific TypeScript types. If the shape is unknown, define an interface.
- **Every interaction mapped:** If a user can click it, hover it, or type in it, there must be a corresponding callback prop.
- **Edge cases documented:** The specification must address empty, loading, and error states explicitly.
- **Present before proceeding:** Always present your analysis and plan to the user before writing the final specification.
