---
name: Mermaid diagrams for scripts
description: Every script gets an accompanying mermaid diagram explaining its logic and data flow
type: feedback
---

Every script written should have an accompanying mermaid diagram that explains it.

**Why:** Visual documentation of pipeline logic accelerates onboarding and catches structural mistakes (loops that should be DAGs, branches that should be merges) earlier than prose would.

**How to apply:** After writing or modifying a script, create a sibling `.md` file (e.g. `01_script_name.diagram.md`) containing a mermaid flowchart that describes the script's logic, inputs, outputs, and key decision points. This applies retroactively to existing scripts as well — when you next touch a script that lacks a diagram, add one.
