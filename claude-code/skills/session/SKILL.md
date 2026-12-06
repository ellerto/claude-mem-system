---
name: session
description: >
  Start or resume a working thread for one of the configured projects. A thread is a topic worked to
  resolution, not a CLI lifetime — it may span days and may sit parked waiting on a human reply.
  Resumes an existing open/waiting thread in place, otherwise creates the dated folder
  (YYYYMMDD_<topic>/), seeds history.md, loads the project's L1 memory manifest, and registers a
  per-terminal marker so the auto-doc Stop hook knows where to append. Parallel terminals are safe.
  Usage: /session <topic> · /session <project> <topic> · /session --new <topic> ·
  /session done <topic> · /session (shows the board and asks).
---

# Session Manager — thread-scoped

Runs the thread ritual so memory loads correctly, the working folder exists, and the auto-doc hook
has a per-terminal target.

**The unit is a thread, not a session.** A thread is one topic worked to resolution. It keeps a
single `YYYYMMDD_<topic>/` folder whose date is its *first-start* date and is never rewritten.
Resuming the next day appends to that folder — it does not mint a new one.

Why this matters: a session-scoped design breaks in three ways a thread-scoped one does not. A
single global marker means two terminals write into one `history.md`; a date baked into the folder
name splits one multi-day topic across several folders; and nothing records that work is parked
waiting on someone. All three are fixed below.

## Inputs

- `<topic>` — short snake_case subject (e.g. `feature_audit`)
- `<project> <topic>` — explicit project + topic
- `--new <topic>` — force a fresh dated folder even if an open thread exists
- `done <topic>` — close a thread
- nothing — print the board (`threads ls`) and ask which to resume

## Projects (canonical names → roots)

Edit this table to match your own projects before using the skill.

| name | root |
|---|---|
| `example-project` | `$HOME/Documents/Code/example-project` |

This table is the **single source of truth** for project roots. `$HOME/.claude/bin/threads` parses
it; do not duplicate the list anywhere else.

Memory manifests live at `$HOME/.claude/projects/<your-project-id>/memory/projects/<name>.md`.
Adjust to where you installed the memory directory.

## Workflow

Execute the following silently and efficiently. Do not narrate each step — only report the final
context packet.

### 0. Housekeeping

```bash
$HOME/.claude/bin/threads prune
```

Cheap, opportunistic; drops markers whose terminal died over 30 days ago. With **no args** also run
`threads ls`, show it, and ask which thread to resume (or whether to start a new one).

### 1. Resolve project + topic

- Parse args. A single token matching a canonical project name → it's the project (ask for topic).
  Otherwise treat it as topic.
- If project is ambiguous: `pwd` and check if CWD starts with one of the roots → use that project.
  Otherwise ask the user once.
- Topic must be snake_case. Normalize spaces/hyphens.

### 2. Look for an existing thread *before* creating anything

```bash
ls -d <project_root>/2*_<topic>/ 2>/dev/null
```

Read each match's `history.md` frontmatter `state:`:

- an **`open`** or **`waiting`** thread exists → **resume it**. Append `## Resumed <YYYY-MM-DD HH:MM>`
  to its Timeline, flip `state: waiting` → `open`, refresh `updated:` to today, clear `waiting_on:`.
  **Do not create a folder.**
- only **`done`** threads exist, or none, or only pre-thread-model folders with no `state:` key →
  create a new one (step 3).
- `--new` forces a new folder regardless.

### 3. Create the thread folder + history.md (only when step 2 found nothing to resume)

```bash
date +%Y%m%d          # use this literal value; never hard-code a date from memory
SESSION_DIR="<project_root>/<YYYYMMDD>_<topic>"
mkdir -p "$SESSION_DIR"
```

Collision with an existing same-day folder → suffix `_2`, `_3`, …

Write `$SESSION_DIR/history.md` with this template (use the Write tool):

```markdown
---
project: <project>
topic: <topic>
date: <YYYY-MM-DD>        # first start — never rewritten
updated: <YYYY-MM-DD>
state: open               # open | waiting | done
waiting_on:               # free text, only meaningful when state: waiting
---

# <project> — <topic> (<YYYY-MM-DD>)

## Goal


## Timeline

```

`state:` is mandatory on every new thread — it is what puts the thread on the board.

### 4. Register the per-terminal marker

```bash
mkdir -p $HOME/.claude/session-env/$CLAUDE_CODE_SESSION_ID
```

Write `$HOME/.claude/session-env/$CLAUDE_CODE_SESSION_ID/thread.json`:

```json
{
  "project": "<project>",
  "thread_dir": "<absolute path>",
  "history_path": "<thread_dir>/history.md",
  "topic": "<topic>",
  "claude_pid": <$CLAUDE_PID>,
  "session_id": "<$CLAUDE_CODE_SESSION_ID>",
  "started_at": "<ISO8601>",
  "state": "open"
}
```

`$CLAUDE_CODE_SESSION_ID` and `$CLAUDE_PID` are both present in the Bash tool env. **One marker per
terminal** — this is what makes parallel terminals safe. There is no global `current.json`; a shared
marker was the bug that made two terminals log into one `history.md`.

The Stop hook resolves the marker by session id first, then by walking its own parent PID chain
(which is what keeps `/clear` working, since `$CLAUDE_CODE_SESSION_ID` is fixed at process launch
and goes stale if `/clear` mints a new id while the process lives on). No marker = silent no-op.

### 5. Concurrency guard

Before writing the marker, check whether the resolved thread is already held by another **live**
terminal: scan `$HOME/.claude/session-env/*/thread.json` for the same `thread_dir` with a different
`session_id`, and test `kill -0 <claude_pid>`.

If one is live, **do not silently co-write.** Warn once and offer:

- **attach read-only** — proceed without writing a marker, so this terminal's Stop hook stays quiet
  and only the owning terminal documents the thread; or
- **open a sub-thread** — a distinct `<YYYYMMDD>_<topic>_<facet>/` folder with its own marker.

Dead `claude_pid` → the marker is stale, just take over.

### 6. Load memory for the project

Load as little as possible: every file read here stays in the context window for the whole thread.

1. Read `<memory-root>/projects/<project>.md` — the L1 manifest.
2. Read the last ~40 lines of the project root's `history.md`, if present (`tail -n 40`), not the whole file.
3. Do NOT read `feedback/*.md` in bulk. `MEMORY.md` (already loaded) lists every rule with a one-line
   hook. Open a rule file only when its hook matches the task, or when the manifest names it.

Do NOT load `details/*` unless the manifest tells you a specific deep-dive matches the task.

### 7. Also maintain the project-root `history.md`

Only when a **new** thread folder was created in step 3. Append:

```
- <YYYY-MM-DD> — <topic> → ./<YYYYMMDD>_<topic>/
```

Create it with a header `# <project> — thread log` if absent. A resume does not add a line — the
thread already has one.

### 8. Return a compact context packet

Reply to the user with exactly this shape (no extra narration):

```
Thread ready.
• Project: <project>
• Dir: <thread_dir>   (<new | resumed, first started YYYY-MM-DD>)
• Memory loaded: <project_manifest> + <N rule files opened, and why>
• History: <history_path>
• Also open: <N other open/waiting threads — `threads ls`>

What's the goal for this thread?
```

## Thread lifecycle

- **Parking.** If the end of a turn leaves the next step depending on a human reply, set
  `state: waiting` and `waiting_on: <who, on what>` in the frontmatter before the turn ends, and
  refresh `updated:`. This is the mechanism that lets a thread legitimately span days without
  fragmenting into one folder per day.
- **Resuming.** Handled by step 2 — same folder, `## Resumed <date time>` in the Timeline,
  `state` back to `open`.
- **Closing.** `/session done <topic>` → set `state: done`, append a one-line outcome to the
  Timeline, refresh `updated:`, and `mem add-log` a one-line entry.
- **Never auto-close.** Staleness is *reported* by `threads ls` (idle days) and never acted on
  automatically.

## The board — `$HOME/.claude/bin/threads`

| Command | Purpose |
|---|---|
| `threads ls` | open + waiting threads across all project roots, stalest first |
| `threads waiting` | only parked threads, oldest first, with `waiting_on` |
| `threads prune` | drop markers whose terminal is dead and older than 30 days |
| `threads whoami` | this terminal's marker — debugging |

Folders predating the thread model have no `state:` key; `threads` classifies them `legacy` and keeps
them off the board. No migration needed.

## Guardrails

- Never overwrite an existing `history.md`. Only append or edit frontmatter in place.
- If `pwd` is already inside `<project_root>/<YYYYMMDD>_<topic>/`, treat it as a resume.
- Do not write anything outside the project root (the marker under `session-env/` excepted).
- One marker per terminal, never a shared one.
