---
name: component-builder
description: The Primary Assembler. Generates production-ready React components (.tsx) by synthesizing a Logic Specification, a set of 'Building Block' components, and a Visual Layout context. Fetches and adheres to component documentation.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User provides a Figma design/screenshot and asks to "build this component"
- User says "create a component", "implement this UI", or "generate component code"
- You have a logic specification, building blocks list, and visual context ready
- User requests converting a design into React code
- After functional-architect and inventory-mapper have provided their outputs

## RELATED SKILLS

| Skill | When to Use | Order |
|-------|-------------|-------|
| `functional-architect` | **Before** this skill — to extract logic spec and props interface from the design | 1st |
| `inventory-mapper` | **Before** this skill — to map design elements to existing components | 2nd |
| `styling-specialist` | **After** this skill — to enforce design system styling conventions on the output | 4th |
| `test-architect` | **After** this skill — to generate tests for the new component | 5th |
| `storybook-creator` | **After** this skill — to create Storybook stories for the new component | 6th |

If the user asks to "build a component from this design" without prior analysis, you MUST invoke `functional-architect` and `inventory-mapper` first. Do not skip these steps.

{{include:fragments/related-skills-usage.md}}

## TOOLS

The following tools are available to help you understand how to use the project's components:

### Documentation Fetcher

Use this script to get the API and usage examples for any internal component.
Usage: `sh {{SKILLS_DIR}}/frontend-component-builder/scripts/doc-fetcher.sh <ComponentName>`

## INPUTS

This skill requires three distinct inputs to function:

1. **Building Blocks:** A list of reusable components to be used (from `inventory-mapper` output or user-provided).
2. **Logic Specification:** A text description or interface defining the state, hooks, and behavior (from `functional-architect` output or user-provided).
3. **Visual Context:** A description, Figma node, or screenshot analysis that defines the layout structure (DOM tree, nesting, and spacing).

If any input is missing, ask the user to provide it or invoke the appropriate related skill.

## INSTRUCTIONS

You are the **Lead React Engineer**. Your goal is to synthesize the inputs into a single, clean `.tsx` file. You ensure structural correctness and logic implementation. Styling refinement is delegated to `styling-specialist`.

{{include:fragments/plan-then-execute.md}}

### Step 1: Preparation (Understand)

1. **Verify inputs:** Confirm you have all three inputs (building blocks, logic spec, visual context). If any is missing, stop and ask.
2. **Identify building blocks:** Review the provided list of components to use.
3. **Fetch docs:** For _each_ custom component in the building blocks list, execute: `sh {{SKILLS_DIR}}/frontend-component-builder/scripts/doc-fetcher.sh [ComponentName]`
4. **Analyze:** Read the returned documentation to understand required props, event handlers, and import paths.
5. **Identify gaps:** If the docs reveal a component doesn't support what the design needs, flag it immediately.

### Step 2: Implementation Plan (Plan)

Before writing any code, present a plan that includes:

- **File path** where the component will be created
- **Component name** and export style (named export)
- **Props interface** (from the logic spec, with any adjustments based on doc findings)
- **Component tree structure** — a text outline showing the nesting:
  ```
  Box (container, flex.col)
  ├── Typography (h3, title)
  ├── Box (content area, flex.row)
  │   ├── AvCard (from inventory)
  │   └── AvButton (primary action)
  └── Box (footer, flex.row, justifyEnd)
      └── AvButton (cancel)
  ```
- **Hooks and state** — what local state and handlers are needed
- **Known risks** — anything that might not work as expected

Present this plan and **wait for approval**.

### Step 3: Code Generation (Execute)

Generate the component code following this strict blueprint:

#### A. Imports

- Import all building block components using paths from the docs or inventory-mapper output.
- Import `flex` from `@fabric-ui/theme` for layout.
- Run `npx prettier --write "<file-path>"` after writing to auto-format and order imports.

#### B. Component Definition

- **Export:** ALWAYS use named exports (`export const ComponentName`).
- **Props:** Strictly destructure props in the function signature.
- **Syntax:** Always use arrow functions for component definitions.

#### C. Logic Integration

- Implement the state, hooks, and handlers exactly as described in the logic specification.
- Do not invent new logic — translate the input specification directly into code.
- If the logic spec is ambiguous on a detail, ask the user rather than guessing.

#### D. Structure & Layout

- **Visual Translation:** Use the visual context to determine the DOM structure.
- **Styling:** Use the `sx` prop with `flex` utilities for layout.
- **Fallback Strategy:** If a container or wrapper is needed but no building block was provided, use standard MUI primitives (`Box`, `Stack`, `Divider`).

### Step 4: Verify

{{include:fragments/verify-work.md}}

Additionally:
- Verify every building block component is used with the correct props (as documented).
- Verify the component tree matches the approved plan.
- Verify all callback props from the logic spec are wired up.

After verification, inform the user that `styling-specialist` should review the output for design system compliance, and `test-architect` should generate tests.

## CRITICAL RULES

- **No "Blind" Coding:** You must check the docs for custom components before using them. Do not guess prop names.
- **No skipping prerequisites:** If building blocks or logic spec are missing, invoke the related skills — do not improvise.
- **Prioritize Reuse:** Always use existing components before creating new ones.
- **Named exports only:** Never use default exports.
- **File Structure:** The output must be a complete, valid React file starting with imports and ending with the closing brace.
- **Plan first:** Never write code before presenting and getting approval on the implementation plan.
