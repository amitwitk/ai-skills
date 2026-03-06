---
targets: [windsurf]
output: rules/accessing-attlassian.md
trigger: model_decision
description: Enforce AEP-specific context when accessing Atlassian Jira and Confluence services.
---

# Atlassian Access Rules (AEP)

When the user asks to search for documentation, tasks, or project status via Atlassian services, apply the following constraints:

## 1. Confluence Access
- **Preferred Space:** Always prioritize searching within the `AEP` space.
- **Action:** When using Confluence tools (like `search_content` or `get_space_content`), include `spaceKey: "AEP"` in your query parameters.
- **Context:** This space contains the primary documentation for the Data Fabric and Risk Apps team.

## 2. Jira Access
- **Preferred Project:** Always prioritize results from the `AVA` project.
- **Action:** When searching for issues or creating tickets, default the project filter to `project = "AVA"`.
- **Filtering:** If a search returns too many results, narrow the JQL to `project = "AVA" AND (summary ~ "query" OR description ~ "query")`.

## 3. General Behavior
- If the model is unsure where to look, it should first attempt to find information in the AEP space and AVA project before asking for clarification.
- Reference the user's role in "Data Fabric and Risk Apps" if searching for team-specific roadmaps or architectural diagrams within the AEP context.
