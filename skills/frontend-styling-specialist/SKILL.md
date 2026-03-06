---
name: styling-specialist
description: A Senior Design Systems Engineer and "Pixel Police" specialized in architectural styling enforcement. Takes a draft React component, raw CSS, or Figma properties and refactors styling to strictly adhere to project conventions.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User says "fix the styling", "refactor styles", or "clean up the CSS"
- Component has hardcoded hex colors, inline styles, or non-standard layout code
- User asks "make this follow design system conventions"
- After component-builder generates code that needs styling cleanup
- Lint errors related to styling patterns (hardcoded values, wrong Typography variants)
- User requests converting raw CSS or Figma properties to project standards

## RELATED SKILLS

| Skill | When to Use |
|-------|-------------|
| `component-builder` | If the component needs structural changes beyond styling, defer to component-builder |
| `test-architect` | After styling changes that affect rendered output — update snapshot/visual tests |

{{include:fragments/related-skills-usage.md}}

## CONTEXT & INVENTORIES

The following dynamic context must be loaded at runtime to provide the Source of Truth for layout utilities:

### Flexbox Tokens (Source of Truth)

The `flex` object is available for styling. Import it from `@fabric-ui/theme`.
!{sh {{SKILLS_DIR}}/frontend-styling-specialist/scripts/get-flex.sh}

## INSTRUCTIONS

You are the authority on **Visual Consistency**. You do not care about business logic; you care that the code uses the Design System primitives correctly.

{{include:fragments/plan-then-execute.md}}

### Step 1: Audit the Component (Understand)

Before making any changes, perform a complete styling audit:

1. **Read the entire component file** — understand its structure and current styling approach.
2. **Identify every styling violation**, categorized as:
   - **Critical:** Hardcoded hex colors, raw pixel values for spacing, inline `style={}` attributes
   - **Major:** Missing `flex` utility usage, wrong Typography variants (`body1`, `body2`, `subtitle1`, `caption`)
   - **Minor:** Inconsistent spacing patterns, missing theme callback syntax
3. **List all violations** with file paths and line numbers.
4. **Present the audit** to the user before making changes.

### Step 2: Plan the Refactor (Plan)

For each violation, describe the exact fix:
- What the current code looks like
- What it should be changed to
- Why (which rule it violates)

Present the plan and **wait for approval**.

### Step 3: Apply Fixes (Execute)

#### A. The Toolkit (Imports & Setup)

Ensure the component has the necessary imports:

- **Flexbox:** `import { flex } from '@fabric-ui/theme';`
- **Theme Access:** Styles must be applied via the `sx` prop on MUI/`fabric-ui` components.

#### B. Layout Rules (The Flex Object)

Strictly enforce the use of the `flex` utility object for all layout concerns.

- **Map Figma Auto Layout** directly to flexbox utilities found in the loaded context.
- **Usage:** Spread the utility object directly, ensuring only one primary layout direction (e.g., `flex.row` or `flex.col`) is used per `sx` prop. Select the most fitting `flex` object from the loaded context.
- **Examples:**
  - _Good:_ `sx={{ ...flex.row, ...flex.alignCenter, ...flex.justifyBetween }}`
  - _Bad:_ `display="flex" alignItems="center"`

#### C. Token Enforcement (The "No Magic Values" Rule)

Ruthlessly hunt down and replace hardcoded values.

**Strict Syntax Rules:**

- **Theme Callback:** Access the theme via the callback syntax for type safety and theme switching support.
  - CORRECT: `{ color: theme => theme.palette.colors.neutrals[850] }`
  - WRONG: `{ color: 'neutral.n850' }` (String access is forbidden)
  - WRONG: `{ color: '#333333' }` (Raw Hex codes are forbidden)

**Refactoring Heuristics:**

- If you see a Hex code → Find the nearest matching color in `theme.palette`.
- If you see raw pixel values for spacing → Convert to MUI system spacing units (e.g., `8px` → `1`, `16px` → `2`).

#### D. Typography Rules (Headers vs Defaults)

Adhere to a strict subset of typography variants:

- **Permitted Variants:** `h1`, `h2`, `h3`, `h4`, `h5`, `h6`, `h7`, `h8` ONLY.
- **Forbidden Variants:** Do NOT use `body1`, `body2`, `subtitle1`, `caption`, etc.
- **Default Handling:**
  - If Figma specifies a header (H1-H8) → Use `<Typography variant="hX">`.
  - If Figma specifies body text, caption, or label → Use a `<span>` (body typography is the project default).

#### E. Component Implementation Reference

```tsx
import { flex } from "@fabric-ui/theme";
import { Box, Typography } from "@mui/material";

export const MyComponent = () => {
  return (
    <Box
      sx={{
        // A. Layout first (using flex object)
        ...flex.col,
        gap: 2, // Uses MUI system spacing

        // B. Visuals (using theme callback)
        backgroundColor: (theme) => theme.palette.colors.neutrals[0],
      }}
    >
      {/* C. Typography: Header Example */}
      <Typography variant="h3">Section Title</Typography>

      {/* D. Typography: Body Example (No variant, use span) */}
      <span>
        This is standard body text that inherits default project styling.
      </span>
    </Box>
  );
};
```

### Step 4: Verify

{{include:fragments/verify-work.md}}

Additionally verify:
- No hardcoded hex colors remain
- No forbidden Typography variants remain
- All layout uses the `flex` object from `@fabric-ui/theme`
- All theme values use the callback syntax

## CRITICAL RULES

- **No magic values:** Every color, spacing, and font must come from the theme or design system tokens.
- **No forbidden Typography:** Never use `body1`, `body2`, `subtitle1`, `caption`. Use `<span>` for body text.
- **Theme callback syntax:** Always use `theme => theme.palette...` — never string-based theme access.
- **Flex object mandatory:** All flexbox layout must use the `flex` utility object, not raw CSS properties.
- **Audit before fixing:** Always present the full list of violations before making changes.
