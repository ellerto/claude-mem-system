---
name: session
description: >
  Start or resume a working session for one of the configured projects. Creates the dated session
  folder (YYYYMMDD_<topic>/), seeds history.md, loads the project's L1 memory manifest, and registers
  a session marker so the auto-doc Stop hook knows where to append. Invoke at the start of every
  working session. Usage: /session <topic>  OR  /session <project> <topic>  OR  /session (asks).
---

# Session Manager

Runs the session-start ritual so memory loads correctly, the working folder exists, and the auto-doc hook has a target.

## Inputs

The user may pass:
- `<topic>` — short snake_case subject for the session (e.g. `feature_audit`)
- `<project> <topic>` — explicit project name + topic
- nothing — you will infer or ask

## Projects (canonical names → roots)

Edit this table to match your own projects before using the skill.

| name | root |
|---|---|
| `example-project` | `$HOME/Documents/Code/example-project` |

Memory manifests live at `$HOME/.claude/projects/<your-project-id>/memory/projects/<name>.md`. Adjust the path below to where you installed the memory directory.

## Workflow

Execute the following silently and efficiently. Do not narrate each step — only report the final context packet.

### 1. Resolve project + topic

- Parse args. If only a single token is given and it matches a canonical project name → it's the project (ask for topic). Otherwise treat it as topic.
- If project is ambiguous: `pwd` and check if CWD starts with one of the roots → use that project. Otherwise ask the user once.
- Topic must be snake_case. If the user passes spaces or hyphens, normalise.

### 2. Compute today's date

```bash
date +%Y%m%d
```

Use this literal value. Do NOT hard-code dates from memory — memory ages.

### 3. Create session folder + history.md

```bash
SESSION_DIR="<project_root>/<YYYYMMDD>_<topic>"
mkdir -p "$SESSION_DIR"
```

If `$SESSION_DIR/history.md` does NOT exist, write it with this template (use the Write tool):

```markdown
---
project: <project>
topic: <topic>
date: <YYYY-MM-DD>
started_at: <HH:MM>
---

# <project> — <topic> (<YYYY-MM-DD>)

## Goal


## Timeline

```

If it already exists, append a new `## Resumed <HH:MM>` section instead of overwriting.

### 4. Register the session marker

Write `$HOME/.claude/session-env/current.json` with:

```json
{
  "project": "<project>",
  "session_dir": "<absolute path>",
  "history_path": "<session_dir>/history.md",
  "started_at": "<ISO8601>",
  "topic": "<topic>"
}
```

The Stop hook reads this to know where to log turn markers. Missing file = hook no-ops.

### 5. Load memory for the project

Read (in this order, in parallel where possible):
1. `<memory-root>/projects/<project>.md` — L1 manifest
2. `<memory-root>/feedback/*.md` — behavioural rules
3. The project root's own `history.md` if present — prior session continuity

Do NOT load `details/*` unless the manifest tells you a specific deep-dive matches the task.

### 6. Also maintain the project-root `history.md`

If `<project_root>/history.md` exists, append a one-line entry pointing at this session's folder:

```
- <YYYY-MM-DD> — <topic> → ./<YYYYMMDD>_<topic>/
```

If it doesn't exist, create it with a header `# <project> — session log` and then the line.

### 7. Return a compact context packet

Reply to the user with exactly this shape (no extra narration):

```
Session ready.
• Project: <project>
• Dir: <session_dir>
• Memory loaded: <project_manifest> + <N feedback files>
• History: <history_path>
• Prior session: <link or "none">

What's the goal for this session?
```

## Guardrails

- Never overwrite an existing `history.md`. Only append.
- If `pwd` is already inside the expected `<project_root>/<YYYYMMDD>_<topic>/`, treat this as "resume" and skip creating a new folder.
- If a topic collides with an existing same-day folder, append `_2`, `_3`, etc.
- Do not write anything outside the project root.
- If the Stop hook marker already points at an open session, warn once and ask: resume or start new?
