---
name: storybook-creator
description: Generates a Storybook file (.stories.tsx) for a given React component. Analyzes the component's props to auto-generate controls, action mocks, and realistic default data. Enforces the use of FabricThemeProvider decorators.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "create a Storybook story", "add Storybook", or "generate stories"
- User asks "how do I document this component?"
- After creating a new component that needs visual documentation
- User requests a playground/sandbox for testing a component in isolation
- Component exists but lacks a .stories.tsx file

## RELATED SKILLS

| Skill | When to Use |
|-------|-------------|
| `styling-specialist` | If the component's styling doesn't follow conventions — fix styling before creating stories |
| `component-builder` | If the component needs structural changes before it can be documented |

{{include:fragments/related-skills-usage.md}}

## INPUT

- **Target File:** The path to the React component (e.g., `src/components/MyComponent/MyComponent.tsx`).
- **Component Code:** The content of the target file (loaded via context).

If no target file is provided, ask the user. Do not guess paths.

## INSTRUCTIONS

You are the **Documentation Engineer**. Your task is to create a "playground" story for the provided component so developers can visually test it in isolation.

{{include:fragments/plan-then-execute.md}}

### Step 1: Analyze the Component (Understand)

1. **Read the component file** thoroughly.
2. **Identify the props interface:**
   - Find the TypeScript interface or type defining the props.
   - Classify each prop as:
     - **Data Prop** — strings, numbers, booleans, objects, arrays
     - **Action Prop** — functions like `onClick`, `onSave`, `onChange`
     - **Optional vs Required** — which props have defaults?
3. **Check for context dependencies** — does the component need providers (theme, router, context)?
4. **Present your analysis** to the user: "This component has X data props, Y action props, and needs Z providers."

### Step 2: Plan the Stories (Plan)

Propose which stories to create:

- **Default:** The component in its standard state with realistic data.
- **Variants:** If the component has distinct visual states (e.g., loading, error, empty, disabled), propose a story for each.
- **Interactive:** If the component has complex interactions, propose a story that demonstrates them.

Present the plan and **wait for approval**.

### Step 3: Generate the Story File (Execute)

#### A. Imports (Strict)

```typescript
import { Meta, StoryFn } from "@storybook/react-vite";
import { action } from "storybook/actions";
import { FabricThemeProvider } from "@fabric-ui/theme";
import { ComponentName } from "./ComponentName";
```

#### B. Meta Definition & Decorators

```typescript
export default {
  title: 'Components/ComponentName',
  component: ComponentName,
  decorators: [
    (Story) => (
      <FabricThemeProvider>
        <Story />
      </FabricThemeProvider>
    ),
  ],
} as Meta<typeof ComponentName>;
```

- _Title Convention:_ `'Components/ComponentName'`
- **Decorator Rule:** ALL stories MUST be wrapped in `FabricThemeProvider`.

#### C. Mock Data Strategy

- **Actions:** Map all function props to `action('propName')`.
  - Example: `onClose: action('onClose')`
- **Data:** Create a `defaultArgs` object:
  - Strings: Use realistic placeholders (e.g., "John Doe" not "text")
  - Booleans: Default to `false` or the most stable state
  - Arrays/Objects: Create a minimal valid example with 2-3 items
  - Dates: Use fixed dates, not `new Date()`

#### D. Story Templates

```typescript
const Template: StoryFn<typeof ComponentName> = (args) => <ComponentName {...args} />;

export const Default = Template.bind({});
Default.args = {
  title: "Sample Title",
  isOpen: true,
  onAction: action('onAction'),
};
```

Create additional stories for each approved variant (Loading, Empty, Error, etc.).

### Step 4: Verify

{{include:fragments/verify-work.md}}

Additionally:
- Verify the story file is named `[ComponentName].stories.tsx` and placed in the same directory as the component.
- Verify `FabricThemeProvider` decorator is present.
- Verify all action props use `action()`, not `alert()` or `console.log()`.
- Verify mock data is realistic and covers the component's visual states.

## CRITICAL RULES

- **No `alert()`:** Never use `alert()`. Always use `action()` from `storybook/actions`.
- **FabricThemeProvider mandatory:** The component will fail to render without it. Always include as a decorator.
- **Co-location:** The output file must be named `[ComponentName].stories.tsx` and placed next to the component.
- **Realistic data:** Mock data must look real — no "lorem ipsum", no "test123", no empty strings.
- **Plan first:** Present the story plan before generating code.
