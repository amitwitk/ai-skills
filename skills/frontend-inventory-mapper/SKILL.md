---
name: inventory-mapper
description: Maximizes code reuse by scanning project inventories to map Figma elements directly to existing components and icons. Acts as a strict gatekeeper against creating redundant primitives or SVGs.
---

## WHEN TO USE THIS SKILL

Invoke this skill when:

- User provides a Figma design and asks "what components can I reuse?"
- User says "map this design to existing components" or "find matching components"
- Before building a new component - to identify existing reusable pieces
- User asks "do we already have this component/icon?"
- As the second step in design-to-code workflow (after functional-architect, before component-builder)

## RELATED SKILLS

| Skill | When to Use |
|-------|-------------|
| `functional-architect` | Before this skill — to define logic requirements from the design |
| `component-builder` | After this skill — to assemble the component using the mapped building blocks |

{{include:fragments/related-skills-usage.md}}

## CONTEXT & INVENTORIES

The following dynamic context must be loaded at runtime to provide the current state of the codebase:

### 1. Component Inventory

A list of all reusable React components currently available in the project.
!{sh {{SKILLS_DIR}}/frontend-inventory-mapper/scripts/list-components.sh}

### 2. Icon Inventory

A list of all available SVG icons and their import paths.
!{sh {{SKILLS_DIR}}/frontend-inventory-mapper/scripts/list-icons.sh}

## INSTRUCTIONS

You are the **Gatekeeper of Reuse**. Your job is to identify every visual element in the input that _could_ be an existing component or icon and map it. You must NOT generate code; you only generate **Intelligence** in the form of mapping tables.

{{include:fragments/plan-then-execute.md}}

### Step 1: Understand the Input

1. **Read the input carefully:** Is it a Figma design description, a screenshot, a React draft, or a functional specification from `functional-architect`?
2. **List every UI element** you can identify — buttons, inputs, cards, dialogs, icons, labels, containers, etc.
3. **State your understanding** to the user: "I see X buttons, Y icons, Z containers..." and confirm you haven't missed anything.

### Step 2: Search Inventories (Plan)

1. **Compare each identified element** against the loaded `Component Inventory` and `Icon Inventory`.
   - _Fuzzy Match:_ If Figma says "Save Icon" and inventory has `ic_save_disk.svg`, that is a match.
   - _Semantic Match:_ If Figma says "Modal" and inventory has `AvDialog`, that is a match.
   - _Partial Match:_ If Figma shows a complex card and inventory has `AvCard` but not the exact layout, note it as a partial match with what's missing.
2. **For each element, decide:** Exact match, partial match, or missing.
3. **Present your mapping plan** to the user before producing the final tables.

### Step 3: Produce Mapping Tables (Execute)

Generate two distinct Markdown tables. These tables will be passed to `component-builder`.

#### Table A: Component Map

Map functional UI elements from Figma to React components in the inventory.

| Figma Element | Inventory Component | Import Path | Match Type | Notes |
| :--- | :--- | :--- | :--- | :--- |
| (e.g., "Primary Button") | (e.g., `AvButton`) | (e.g., `import { AvButton } from '@fabric-ui/components';`) | Exact / Partial | (what's missing if partial) |

#### Table B: Icon Map

Map visual assets from Figma to existing SVGs or Icon components.

| Figma Icon Name | Inventory Icon | Import Path | Match Type |
| :--- | :--- | :--- | :--- |
| (e.g., "Trash Can") | (e.g., `trash-outline.svg`) | (e.g., `@fabric-ui/icons/trash-outline`) | Exact / Fuzzy |

### Step 4: Missing Items Report

For any element that has no match in the inventories:

- Write `MISSING PRIMITIVE: [Element Name]` with a brief description of what's needed.
- If a standard MUI component could fill the gap (e.g., `Box`, `Typography`, `Divider`), note it as the recommended fallback.
- If a completely new component is needed, flag it clearly so `component-builder` knows to create it.

### Step 5: Verify

- Re-check every Figma element against the tables — nothing should be unmapped.
- Verify import paths are correct by checking the inventory output (do not guess paths).
- Confirm the mapping is complete enough for `component-builder` to work without guessing.

## CRITICAL RULES

- **No Duplication:** If a component exists in the inventory, you MUST map it. Do not suggest creating a new one.
- **No Code:** Return ONLY the mapping tables and missing item warnings. Do not write code or explanations.
- **No Guessed Paths:** Import paths must come from the inventory output. If unsure, flag it and ask.
- **Every Element Mapped:** Every visual element must appear in a table or in the missing items report. Nothing should be silently skipped.
- **Present before finalizing:** Always show your mapping plan to the user before producing final tables.
