# Frontmatter schema

Every memory file under `template/` (and any file you add under your own `projects/`, `shared/`, `feedback/`, `reference/`, or `details/`) starts with a YAML frontmatter block. The block exists so:

- `mem ls` can list memories with one-line descriptions without reading bodies.
- The agent can decide *whether* to load a file based on the description alone, before paying for the body.
- `mem orphans` and `mem links` can do connectivity checks without parsing prose.

## Required fields

```yaml
---
name: <readable name>
description: "<one-liner used by mem ls and by the agent's relevance check>"
type: <project | feedback | reference>
---
```

- **`name`**: human-readable. Doesn't need to match the filename.
- **`description`**: one line, ≤120 characters, written so the agent can decide relevance from the description alone. Avoid jargon the agent can't resolve from the L0 index.
- **`type`**: one of `project`, `feedback`, `reference`. (We use only three types — the directory layout already encodes the rest.)

Optional fields:

- `tags`: list of short snake_case or kebab-case tokens, used in `MEMORY.md` rows for triggered loading.
- `originSessionId`: UUID of the session that produced the memory, useful when you want to trace claims back to a transcript. Safe to omit.

## The four file shapes

### 1. Project manifest — `projects/<name>.md`

```markdown
---
name: <project>
description: "<one-line elevator pitch for the project>"
type: project
tags: [tag1, tag2, ...]
---

# <Project name>

**Location:** /path/to/project
**Status:** <active | dormant | archived>

## Core model
<the one-paragraph mental model someone needs to understand this project>

## Key facts
- ...
- ...

## Deep dives
- <topic> → [details/<file>.md](../details/<file>.md)

## Related
- [shared/<topic>.md](../shared/<topic>.md)
- [other-project](other-project.md)
```

Manifests are the most-loaded L1 files. Keep them ~30–60 lines. Push narrative and post-mortems into `details/`.

### 2. Feedback rule — `feedback/<rule>.md`

```markdown
---
name: <rule name>
description: "<what the rule says, one line>"
type: feedback
---

<the rule itself, one or two sentences, imperative voice>

**Why:** <the reason, ideally tied to a past incident or stable preference>

**How to apply:** <when this triggers and what the agent should do>
```

The `Why` line lets the agent judge edge cases instead of mechanically following the rule. The `How to apply` line tells it *when* the rule fires.

### 3. Cross-project knowledge — `shared/<topic>.md`

```markdown
---
name: <topic>
description: "<what this connects, one line>"
type: reference
tags: [topic, ...]
---

# <Topic>

<which projects this concerns and what they share>

<diagrams, conventions, canonical sources of truth>
```

Used when two or more projects reference the same data, the same source-of-truth file, or the same conceptual model. Always linked from the manifests of the projects it ties together.

### 4. Deep dive / detail — `details/<topic>.md`

```markdown
---
name: <specific detail>
description: "<one-liner — usually too narrow to belong in a manifest>"
type: project
---

# <Detail>

<deep technical context, session history, gotchas, post-mortem>
```

Linked from at least one manifest's "Deep dives" section. Never linked from `MEMORY.md`. If `mem orphans` reports a `details/*.md` as orphan, either link it or delete it.

## A note on `reference/`

Files under `reference/` are tiny pointer pages — a contact, a dashboard URL, a wiki link. Use the **feedback rule** shape but with `type: reference`. They appear in `MEMORY.md` for discoverability but bodies stay short.

## Validation

`bash bin/mem ls` reads only frontmatter. If it shows `(no description)` for a file, fix the frontmatter — the file is invisible to discovery without it.
