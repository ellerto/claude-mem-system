# claude-mem-system

A token-efficient, progressively-disclosed memory system for Claude Code (and any LLM-agent harness with hooks). Markdown files, organised into tiers, retrieved by `grep` rather than `Read`, kept honest by a `lint` cadence.

## Lineage

This system integrates three earlier ideas, none of which on its own is a working harness-side memory:

- **[Andrej Karpathy's LLM Wiki proposal](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f)** — small linked markdown files, ingest / query / lint operations, persistent compounding artifact. The core inspiration.
- **[TurboQuant](https://github.com/0xSero/turboquant)** — *compress to essentials, decode on demand*. The principle behind the tier model: keep L0 small enough to always carry; load L1/L2 only when a question demands.
- **[mempalace](https://github.com/mempalace/mempalace)** — convergent prior art for LLM memory, with a different (palace) metaphor and a different (vector-store) backend.

See [`ATTRIBUTIONS.md`](ATTRIBUTIONS.md) for full credits and license posture (MIT applies here without conflict from any of the above).

## What it gives you

- A **layout**: `MEMORY.md` (always-loaded index), `INDEX.md` (cross-cutting topic map), `projects/` (one manifest per project), `shared/` (cross-project knowledge), `feedback/` (behavioural rules), `details/` (deep-dive docs), `reference/` (small pointers), `log.md` (append-only event log).
- A **retrieval discipline**: prefer `grep` over `Read`, lazy-load deeper tiers, never speculatively load L2.
- A **helper**: `bin/mem` with subcommands `grep · show · ls · stale · orphans · links · log · add-log · lint`.
- A **schema**: YAML frontmatter (`name`, `description`, `type`) for every file, so `mem ls` lists memories with one-liners and `mem orphans` / `mem links` keep the wiki connected.
- **Claude Code wiring**: a `/session` skill that creates dated session folders, registers a marker, and lazy-loads the right manifest; a Stop hook that trails turn markers into the active session's `history.md`.

## Layout

```
claude-mem-system/
├── README.md            (you are here)
├── LICENSE              MIT, © Weizmann Institute of Science
├── ATTRIBUTIONS.md      Karpathy / TurboQuant / mempalace credits
├── CHANGELOG.md
├── CONTRIBUTING.md
├── docs/
│   ├── architecture.md          tier model + token math
│   ├── retrieval-discipline.md  the 5-step grep-first rules
│   ├── frontmatter-schema.md    YAML conventions per file type
│   ├── hooks-and-skills.md      /session + Stop-hook wiring
│   └── installation.md          adoption guide
├── template/            drop into your own memory dir
│   ├── README.md, MEMORY.md, INDEX.md, log.md
│   └── feedback/{project_structure,memory_lint,mermaid_diagrams}.md
├── bin/mem              the helper (bash, no deps beyond rg or grep)
├── claude-code/         harness integration
│   ├── skills/session/SKILL.md
│   ├── hooks/append_session_history.sh
│   ├── hooks/thread_context_on_start.py
│   ├── hooks/log_memory_reads.py
│   └── settings.example.json
└── examples/example-project.md
```

## Quickstart

```bash
# 1. Pick a memory directory for your harness. For Claude Code, the natural
#    home is under ~/.claude/projects/<your-project-id>/memory/.
MEM=~/.claude/projects/my-project/memory
mkdir -p "$MEM"/bin

# 2. Copy the template skeleton + the helper.
cp -r template/. "$MEM"/
cp bin/mem "$MEM"/bin/mem
chmod +x "$MEM"/bin/mem

# 3. Sanity-check.
( cd "$MEM" && bash bin/mem ls && bash bin/mem lint )

# 4. Wire the Claude Code harness (optional but recommended).
mkdir -p ~/.claude/skills/session ~/.claude/hooks
cp claude-code/skills/session/SKILL.md ~/.claude/skills/session/SKILL.md
cp claude-code/hooks/append_session_history.sh claude-code/hooks/thread_context_on_start.py claude-code/hooks/log_memory_reads.py ~/.claude/hooks/
chmod +x ~/.claude/hooks/*.sh ~/.claude/hooks/*.py
# Then merge the "hooks" block and "autoMemoryDirectory" from claude-code/settings.example.json into
# your ~/.claude/settings.json.

# 5. Start your first session.
#    /session <project> <topic>
```

Full guide: [`docs/installation.md`](docs/installation.md).

## When to use this

- You drive Claude Code (or any agent harness) across **multiple projects** and want to stop pasting the same context every session.
- You care about **tokens**: you'd rather spend them on the actual problem than on re-loading an unchanged corpus each turn.
- You want memory you can **read yourself**: plain markdown, plain `grep`, no embeddings to debug.
- You want a **lint loop** that surfaces stale claims before they mislead you.

## When this is the wrong tool

- You want semantic search over a large unstructured corpus → look at mempalace or a vector-store solution.
- You want a single-project tool that ships with a UI → this is harness scaffolding, not an app.
- You want zero markdown discipline — this system asks you to keep frontmatter tidy and run `mem lint` periodically.

## Status

`0.1.0` — initial public extraction from a long-running personal instance. The mechanics are battle-tested; the polish (CI, formal tests, packaging) is not. PRs welcome — see [`CONTRIBUTING.md`](CONTRIBUTING.md).
