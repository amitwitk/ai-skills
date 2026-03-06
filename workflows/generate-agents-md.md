---
description: Generate an AGENTS.md file for a given directory by investigating its structure, conventions, and patterns
targets: [windsurf, gemini]
---

# Generate AGENTS.md for a Directory

When the user provides a target directory path, follow these steps to create a high-quality `AGENTS.md` file with a strong focus on **architecture and design decisions**.

## Steps

1. **Validate the directory exists** — Use `list_dir` on the provided directory to confirm it exists and see its top-level contents.

2. **Investigate the directory structure** — Use `find_by_name` with pattern `*` and `MaxDepth: 3` to map out the full tree of files and subdirectories. Note:
   - File types and extensions present (e.g., `.ts`, `.tsx`, `.py`, `.java`, `.proto`)
   - Naming conventions (e.g., PascalCase components, camelCase hooks, kebab-case files)
   - Folder organization patterns (e.g., feature folders, barrel exports via `index.ts`)
   - Test file conventions (e.g., `*.test.tsx`, `*.spec.ts`, `__tests__/`)
   - Config files (e.g., `tsconfig.json`, `package.json`, `build.gradle`, `pyproject.toml`)

3. **Read key files for deeper understanding** — Read up to 8-12 representative files to understand:
   - The tech stack and frameworks in use (check `package.json`, `build.gradle`, `requirements.txt`, etc.)
   - **How components/modules depend on each other** — trace import chains, identify the dependency graph
   - **Data flow** — how data enters, transforms, and exits the module (APIs, hooks, context, props)
   - **Key abstractions** — interfaces, base classes, shared types, config objects that drive behavior
   - **Integration boundaries** — how this module connects to the rest of the app (routes, context providers, shared libs)
   - Coding style (functional vs class-based, naming conventions, export patterns)
   - Existing lint/format configs if present

4. **Check for parent AGENTS.md files** — Look for any `AGENTS.md` files in parent directories up to the workspace root. Read them to avoid duplicating instructions that are already inherited.

5. **Synthesize findings into an AGENTS.md** — Create the `AGENTS.md` file in the target directory. **Architecture and data flow sections should be the most detailed parts.** Use these sections (include only those that are relevant):

   ```markdown
   # [Directory Name] — Agent Guidelines

   Brief 1-2 sentence description of what this directory contains and its role in the project.

   ## Architecture Overview
   - High-level description of the module's architecture and design philosophy
   - Diagram or description of the main layers/tiers (e.g., controller → service → persistence)
   - Key design patterns used (e.g., config-driven rendering, adapter pattern, feature-flag gating)
   - How this module fits into the broader application (entry points, routes, feature flags)

   ## Data Flow
   - Step-by-step description of how data moves through the module
   - Entry points (API calls, user actions, context providers)
   - Transformation pipeline (hooks chain, service layers, middleware)
   - Output (rendered UI, gRPC responses, DB writes, events)
   - Include a text-based flow diagram if the flow has 3+ steps

   ## Key Abstractions & Interfaces
   - Central types/interfaces that drive the module's behavior
   - Config objects and their role (e.g., GalleryConfig, FilterDefinition)
   - Extension points — where new features plug in without modifying existing code

   ## Module Boundaries & Dependencies
   - What this module imports from the rest of the app (shared libs, context, routes)
   - What this module exports for others to consume
   - External service dependencies (APIs, gRPC, databases)

   ## Tech Stack
   - List frameworks, languages, key libraries

   ## File Structure & Naming Conventions
   - Describe the folder organization pattern
   - File naming rules (e.g., PascalCase for components, camelCase for hooks)
   - How files relate to each other (e.g., each feature has hooks.ts, components.tsx, types.ts)

   ## Coding Conventions
   - Import ordering rules
   - Export patterns (named vs default)
   - Component/class patterns
   - State management approach
   - Error handling patterns

   ## Styling Conventions (if applicable)
   - How styles are applied
   - Color usage rules
   - Layout utilities

   ## Testing Conventions
   - Test file naming and location
   - Testing framework and utilities
   - Mocking patterns

   ## Do's and Don'ts
   - **Do**: List concrete positive practices observed
   - **Don't**: List anti-patterns to avoid
   ```

6. **Review the generated file** — Re-read the created `AGENTS.md` and verify:
   - **Architecture and data flow are the most detailed sections** — they should make the module's design immediately clear to a new developer or AI agent
   - Instructions are **specific and actionable** (no vague "write good code")
   - No redundancy with parent `AGENTS.md` files
   - Uses clear markdown formatting (headers, bullet points, code blocks)
   - Stays focused on the directory's specific purpose
   - File is concise — aim for **50-100 lines**, not a novel

7. **Report completion** — Tell the user the `AGENTS.md` has been created and give a brief summary of what it covers.
