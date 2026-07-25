# Frontmatter schema

Every memory file under `template/` (and any file you add under your own `projects/`, `shared/`, `feedback/`, `reference/`, or `details/`) starts with a YAML frontmatter block. The block exists so:

- `mem ls` can list memories with one-line descriptions without reading bodies.
- The agent can decide *whether* to load a file based on the description alone, before paying for the body.
- `mem orphans` and `mem links` can do connectivity checks without parsing prose.

## Required fields

```yaml
---
name: <file's basename without .md>
description: <one-liner used by mem ls, by native recall, and by the agent's relevance check>
metadata:
  type: user | feedback | project | reference
---
```

- **`name`**: the filename stem, verbatim. See "Why `name` is the filename stem" below — this is a deliberate choice, not the only possible one.
- **`description`**: one line, ≤120 characters, written so the agent can decide relevance from the description alone. Avoid jargon the agent can't resolve from the L0 index.
- **`type`**, nested under `metadata`: one of `user`, `feedback`, `project`, `reference`. The directory layout encodes the rest.
  - `user` — who the user is: role, expertise, standing preferences.
  - `feedback` — guidance on how the agent should work. Include the *why*.
  - `project` — ongoing work, goals, constraints not derivable from code or git history.
  - `reference` — pointers to external resources, and deep dives too narrow for a manifest.

Optional, also nested under `metadata`:

- `title`: the human-readable name, when it differs from the stem and isn't already the body's H1.
- `tags`: list of short snake_case or kebab-case tokens, used in `MEMORY.md` rows for triggered loading.
- `originSessionId`: UUID of the session that produced the memory, useful when you want to trace claims back to a transcript. Safe to omit.

### Why `name` is the filename stem

Claude Code's native file-based memory reads this same frontmatter shape, and its convention is that
bodies cross-reference each other as `[[name]]`. If `name` is a prose title, every `[[…]]` in the
wiki dangles. Setting `name` to the filename stem makes links resolve by construction and keeps one
identifier for a memory instead of three (filename, title, link target).

The native docs suggest kebab-case slugs. **Snake_case stems are equally valid** — pick one and hold
it. What matters is that `name`, the filename, and every `[[link]]` agree. Converting an existing
wiki from one to the other means rewriting every link, which buys nothing.

### Why `type` is nested under `metadata`

The native contract nests it. Keeping the nesting means the same directory works whether it is read
by `bin/mem`, by the agent following this doc, or by the harness's own memory loader — no translation
layer, no second schema to maintain.

**One deliberate deviation from native:** native memory is "one file, one fact". This system keeps
multi-fact **manifests** at L1, because the tiering is the whole point — a manifest is what lets the
agent load one file instead of thirty. Facts that are genuinely standalone still get their own file.

## The four file shapes

### 1. Project manifest — `projects/<name>.md`

```markdown
---
name: <project>
description: <one-line elevator pitch for the project>
metadata:
  type: project
  tags:
    - tag1
    - tag2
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
name: <rule_name>
description: <what the rule says, one line>
metadata:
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
description: <what this connects, one line>
metadata:
  type: reference
  tags:
    - topic
---

# <Topic>

<which projects this concerns and what they share>

<diagrams, conventions, canonical sources of truth>
```

Used when two or more projects reference the same data, the same source-of-truth file, or the same conceptual model. Always linked from the manifests of the projects it ties together.

### 4. Deep dive / detail — `details/<topic>.md`

```markdown
---
name: <specific_detail>
description: <one-liner — usually too narrow to belong in a manifest>
metadata:
  type: reference
---

# <Detail>

<deep technical context, session history, gotchas, post-mortem>
```

Linked from at least one manifest's "Deep dives" section. Never linked from `MEMORY.md`. If `mem orphans` reports a `details/*.md` as orphan, either link it or delete it.

## A note on `reference/`

Files under `reference/` are tiny pointer pages — a contact, a dashboard URL, a wiki link. Use the **feedback rule** shape but with `metadata.type: reference`. They appear in `MEMORY.md` for discoverability but bodies stay short.

`details/` files also carry `metadata.type: reference` — they are deep dives, not project state. The distinction is reach, not subject matter: a manifest is loaded on a trigger keyword, a detail only when a manifest points at it.

## Validation

`bash bin/mem ls` reads only frontmatter. If it shows `(no description)` for a file, fix the frontmatter — the file is invisible to discovery without it.
