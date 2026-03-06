### Using Related Skills

When a task overlaps with another skill's expertise, **delegate to that skill** rather than improvising. This ensures consistent quality across the codebase.

**How to use a related skill:**
1. Identify the sub-task that matches the related skill's purpose (listed in the RELATED SKILLS section).
2. Follow that skill's full workflow — do not skip steps or take shortcuts.
3. Feed the output of one skill as input to the next (e.g., inventory-mapper output feeds into component-builder).

**When to use related skills:**
- If your task produces React components → invoke `styling-specialist` to verify styling conventions.
- If your task produces new code files → invoke `test-architect` to generate tests.
- If your task needs to identify reusable components → invoke `inventory-mapper` first.
- If your task creates a component from a design → invoke `functional-architect` first for the logic spec, then `inventory-mapper` for building blocks.
