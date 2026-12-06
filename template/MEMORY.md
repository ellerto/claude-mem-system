# Memory Index (L0)

Tiered memory — **always-loaded index only**. Load deeper tiers on demand.
System: [README.md](./README.md) · Topic map: [INDEX.md](./INDEX.md) · Log: [log.md](./log.md)

Index links: prefer `[[name]]` (name = file stem); it is shorter than `[name](path.md)`. Keep this file under 15 KB (`bash bin/mem size`).

## Retrieval discipline (token efficiency)

1. **Fact lookup → grep, not Read.** `bash bin/mem grep <pattern>` returns matching lines; Read returns whole files (10–100× more tokens).
2. **Need broader context** around a hit → then Read the file the hit pointed at.
3. **Cross-project question** → load INDEX.md. Otherwise skip it.
4. **System-only question** (settings, skills, harness, MCP) → skip all project memory.
5. **"What did I work on lately?"** → `bash bin/mem log 20`, not manifest scans.

Helper bin: `./bin/mem` — subcommands: `grep · show · ls · stale · orphans · links · log · add-log · lint`.

## L1 — Project manifests (load when a trigger keyword matches)

<!-- Add one row per project, e.g.:
- [project-name](projects/project-name.md) `tag1·tag2·tag3` — one-line elevator pitch
-->

## Shared (cross-project, load when relevant)

<!-- Add one row per shared/<topic>.md, e.g.:
- [topic-name](shared/topic-name.md) `tag1·tag2` — what this connects
-->

## Feedback (behavioural rules — load when starting project work)

- [project_structure](feedback/project_structure.md) — folder layout convention for project work
- [memory_lint](feedback/memory_lint.md) — when/how to run `mem lint` to keep memory clean
- [mermaid_diagrams](feedback/mermaid_diagrams.md) — every script gets a `.diagram.md` companion

## Loading order (compact)

1. This file. (INDEX.md only when cross-cutting.)
2. Project mentioned → grep first; Read manifest only if you need the full context.
3. `feedback/*` only when starting actual work.
4. `details/*` only when a manifest points you there.
5. Don't speculatively load L2. Prefer current code / `git log` over stale memory.
