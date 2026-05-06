# Claude Code wiring: hooks and skills

The memory directory is dead text on its own. Two pieces of harness wiring make it active:

1. A **`/session`** skill that runs the session-start ritual: creates a dated working folder, seeds `history.md`, registers a session marker, and selectively loads memory.
2. A **Stop hook** that, after every turn, appends a one-line trailer to the active session's `history.md` so you have a record of when turns happened.

Both pieces are shipped under `claude-code/` in this repo; the `template/` skeleton on its own does not require either, but most users want them.

## The session marker

The contract between the skill and the hook is a JSON marker file at `~/.claude/session-env/current.json`:

```json
{
  "project": "<project>",
  "session_dir": "/absolute/path/to/<YYYYMMDD>_<topic>",
  "history_path": "/absolute/path/to/<YYYYMMDD>_<topic>/history.md",
  "started_at": "<ISO8601>",
  "topic": "<topic>"
}
```

- The **`/session`** skill writes this file when a session starts.
- The **Stop hook** reads `history_path` from this file. If the marker is missing, the hook silently no-ops — no session, no trailer.

This decoupling lets you start sessions from anywhere; the hook never has to know about projects or naming conventions.

## The `/session` skill

Source: `claude-code/skills/session/SKILL.md`.

What it does, in order:

1. **Resolve project + topic.** If only a topic is given, infer the project from `pwd` matching a known root. If both, normalise the topic to snake_case.
2. **Compute today's date** with `date +%Y%m%d` *now*. Never reuse a date from prior turns or memory — memory ages.
3. **Create the session folder** at `<project_root>/<YYYYMMDD>_<topic>/` and seed `history.md` with a frontmatter block plus a `## Goal` and `## Timeline` outline.
4. **Register the session marker** at `~/.claude/session-env/current.json`.
5. **Lazy-load memory**: read `projects/<project>.md`, all `feedback/*.md`, and the project root's prior `history.md` in parallel. *Do not* speculatively load `details/*`.
6. **Update the project-root history log** with a one-line pointer at the new session folder.
7. **Return a compact context packet** (project, dir, what loaded, prior session) and ask for the session's goal.

The skill is the place where lazy loading actually happens. If you skip the skill, you have to manage L1 loads by hand — workable, but tedious.

## The Stop hook

Source: `claude-code/hooks/append_session_history.sh`.

What it does:

1. Read the session marker; exit silently if absent.
2. Drain stdin (Claude Code's Stop-hook payload) and extract the first 8 chars of `session_id`.
3. Append a single line to `history.md`: `- HH:MM — turn end (sid:xxxxxxxx)`.

That's it. Substantive notes are written by the agent itself during the turn; the hook just guarantees a turn marker even if the agent forgets to log.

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
- No database. The marker file is the entire shared-state surface between skill and hook.
