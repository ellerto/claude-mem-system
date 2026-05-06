# Memory directory

This is your memory directory. The system that drives it is documented at the [`claude-mem-system`](https://github.com/) upstream repo (replace this URL once you've forked / cloned it).

## What lives here

- `MEMORY.md` — L0 index. Always loaded by the agent. Keep it under ~60 lines; it grows by adding pointer rows, not bodies.
- `INDEX.md` — cross-cutting topic map. Loaded only when a question spans multiple projects.
- `log.md` — append-only chronological event log. Use `bash bin/mem add-log "<text>"` — never edit by hand.
- `projects/` — one manifest per project (~30–60 lines).
- `shared/` — knowledge that ties two or more projects together.
- `feedback/` — behavioural rules the agent should follow when working.
- `reference/` — small pointer pages (contacts, dashboards, links).
- `details/` — deep technical dives, post-mortems, narrative session histories. Loaded only when a manifest points at one of these explicitly.
- `bin/mem` — helper script: `mem grep | show | ls | stale | orphans | links | log | add-log | lint`.

## First steps

1. Fill in `MEMORY.md` — add a row under "L1 — Project manifests" for each project you want to track.
2. Create `projects/<name>.md` for each of those projects (see `examples/example-project.md` upstream for a template).
3. Run `bash bin/mem lint` to confirm the wiki is connected (no orphans, no broken links).
4. Start a session via the `/session <project> <topic>` skill (if installed) or by `cd`ing into a session folder and writing your own `history.md`.

## Discipline reminders

- Prefer `bash bin/mem grep <term>` over `Read` for fact lookups.
- Don't speculatively load `details/*` — wait until a manifest points you there.
- Run `bash bin/mem lint` after a few new memories, and monthly thereafter.
- Treat memory >30 days old as a *claim about the past*, not the live state — verify in the code before acting.
