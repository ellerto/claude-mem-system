# Claude Code wiring: hooks and skills

The memory directory is dead text on its own. Two pieces of harness wiring make it active:

1. A **`/session`** skill that runs the thread ritual: resumes or creates a dated working folder, seeds `history.md`, registers a per-terminal marker, and selectively loads memory.
2. A **Stop hook** that, after every turn, refreshes a one-line trailer in the active thread's `history.md` so you have a record of when turns happened.
3. A **`threads` board** that lists what is open, what is parked, and on whom.

All three are shipped in this repo (`claude-code/`, `bin/threads`); the `template/` skeleton on its own does not require them, but most users want them.

## The thread marker

The contract between the skill and the hook is a JSON marker file, **one per terminal**:

```
~/.claude/session-env/<CLAUDE_CODE_SESSION_ID>/thread.json
```

```json
{
  "project": "<project>",
  "thread_dir": "/absolute/path/to/<YYYYMMDD>_<topic>",
  "history_path": "/absolute/path/to/<YYYYMMDD>_<topic>/history.md",
  "topic": "<topic>",
  "claude_pid": 12345,
  "session_id": "<CLAUDE_CODE_SESSION_ID>",
  "started_at": "<ISO8601>",
  "state": "open"
}
```

- The **`/session`** skill writes this file when a thread starts or resumes.
- The **Stop hook** resolves it in two steps: the `session_id` handed to it on stdin, then — if that misses — by walking its own parent PID chain (capped at 6 levels) looking for a marker whose `claude_pid` is one of its ancestors. If both miss, the hook silently no-ops.

**Why one marker per terminal.** An earlier version used a single global `current.json`. Two terminals meant the second `/session` overwrote the first's marker and *both* terminals' turn markers appended to the *same* `history.md`. Per-terminal markers are what make parallel terminals safe.

**PID reuse is guarded.** A marker matched by PID is used only if it was written *after* that process started (`/proc/<pid>/stat` field 22 plus `/proc/stat` `btime`). An older marker belongs to a dead terminal whose pid got recycled, and using it would log into an unrelated project's `history.md` — the exact failure this design exists to prevent.

**Why the PID fallback.** `$CLAUDE_CODE_SESSION_ID` is fixed when the process launches. If `/clear` mints a new session id, the env var goes stale while the terminal process lives on — the PID match still lands on the right terminal. If `/clear` keeps the id, the first step already worked. The design is correct either way, which is deliberate: `/clear` behavior is not verifiable from inside a session and should not be guessed at.

This decoupling lets you start threads from anywhere; the hook never has to know about projects or naming conventions.

## The `/session` skill

Source: `claude-code/skills/session/SKILL.md`.

What it does, in order:

1. **Prune** dead markers, opportunistically.
2. **Resolve project + topic.** If only a topic is given, infer the project from `pwd` matching a known root. If both, normalize the topic to snake_case.
3. **Look for an existing thread** — glob `<project_root>/2*_<topic>/` and read each `history.md` frontmatter `state:`. An `open` or `waiting` thread is **resumed in place**; only `done`, `legacy`, or no match creates a folder. This is what stops one multi-day topic from splitting into one folder per day.
4. **Create the thread folder** at `<project_root>/<YYYYMMDD>_<topic>/` (when nothing was resumed) and seed `history.md` with `project`, `topic`, `date`, `updated`, `state`, `waiting_on` plus a `## Goal` and `## Timeline` outline. Compute the date with `date +%Y%m%d` *now* — never reuse one from memory.
5. **Check for a live co-writer** on the same thread and warn rather than silently co-writing.
6. **Register the per-terminal marker** at `~/.claude/session-env/<session-id>/thread.json`.
7. **Lazy-load memory**: read `projects/<project>.md` and the tail of the project root's prior `history.md`. Open a `feedback/*.md` rule only when its one-line hook in `MEMORY.md` matches the task. *Do not* speculatively load `details/*`.
8. **Update the project-root history log** with a one-line pointer — new threads only.
9. **Return a compact context packet** (project, dir, what loaded, other open threads) and ask for the thread's goal.

The skill is the place where lazy loading actually happens. If you skip the skill, you have to manage L1 loads by hand — workable, but tedious.

## The `SessionStart` hook: `thread_context_on_start.py`

Source: `claude-code/hooks/thread_context_on_start.py`. Event `SessionStart`, matcher `^(resume|clear|compact)$`.

After `/clear`, a resume or a compaction, the model has lost the thread it was working on. The hook finds the terminal's `thread.json` marker (by session id, else by the parent process chain) and injects a short block: thread folder, `state`, `waiting_on`, and the last Timeline lines of `history.md`. The block is at most 1500 characters, so it keeps the loaded context small. Any failure exits 0 with no output, and the history file is read with a timeout so a dead network mount cannot hang session start.

## The `PostToolUse` hook: `log_memory_reads.py`

Source: `claude-code/hooks/log_memory_reads.py`. Event `PostToolUse`, matcher `^Read$`.

It appends one TSV line per memory file read to `~/.claude/logs/memory-reads.tsv` and prints nothing, so it adds no context. The log shows which rules and manifests are used. Use it to merge or retire the unused ones and keep the always-loaded index small:

```bash
cut -f3 ~/.claude/logs/memory-reads.tsv | sort | uniq -c | sort -rn
```

It sees only the `Read` tool. Files read through Bash (`cat`, `mem show`) are not counted.

## Thread state

`history.md` frontmatter carries `state: open | waiting | done`, plus `waiting_on:` naming who is blocking. Parking a thread (`waiting`) is what lets it legitimately span days instead of fragmenting. Threads are never auto-closed; staleness is reported by `threads ls`, never acted on.

Folders that predate this model have no `state:` key. They are classified `legacy` and stay off the board — no migration required.

## The `threads` board

Source: `bin/threads`. Install it at `~/.claude/bin/threads`.

| Command | Purpose |
|---|---|
| `threads ls` | open + waiting threads across all project roots, stalest first |
| `threads waiting` | only parked threads, oldest first, with `waiting_on` |
| `threads prune` | drop markers whose terminal is dead and older than 30 days |
| `threads whoami` | this terminal's marker — debugging |

It parses the project→root table straight out of `SKILL.md`, so that table stays the single source of truth and the list is never duplicated.

## The Stop hook

Source: `claude-code/hooks/append_session_history.sh`.

What it does:

1. Drain stdin (Claude Code's Stop-hook payload) and read `session_id`.
2. Resolve the thread marker: by session id, then by PID chain; exit silently if both miss.
3. Write `- HH:MM — turn end (sid:xxxxxxxx)` at the tail of `history.md` — **rewriting the existing trailer** if the last line is already one, rather than appending a second.

That's it. Substantive notes are written by the agent itself during the turn; the hook just guarantees a turn marker even if the agent forgets to log. The rewrite-in-place rule matters: appending every turn buries the agent's own timeline entries under a wall of near-identical trailers. The file is replaced atomically (`os.replace`), so a crash mid-write cannot truncate your history.

The hook exits 0 on every error path. A broken hook should never disrupt a turn.

## `settings.example.json`

Source: `claude-code/settings.example.json`.

A minimal Claude Code settings block showing only the part this system needs — the Stop-hook registration. Merge this block into your existing `~/.claude/settings.json`; do not overwrite the whole file.

```json
{
  "hooks": {
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "<absolute path to>/append_session_history.sh"
          }
        ]
      }
    ]
  }
}
```

The empty `matcher` means the hook fires after every turn, regardless of which tools were used.

## What you do *not* need

- No vector store, no embeddings, no MCP server. The whole pipeline is `bash` plus markdown.
- No daemon. The hook fires synchronously at turn end and exits in milliseconds.
- No database. The marker files are the entire shared-state surface between skill and hook.
- No lock manager. Concurrency is handled by giving each terminal its own marker and warning when two want the same thread.
