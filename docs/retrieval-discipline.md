# Retrieval discipline

Memory is only token-efficient if the agent actually retrieves selectively. Without discipline, the agent will `Read` whole files for facts that `grep` could have surfaced in a tenth of the tokens, and the tier model collapses back into a flat load.

These five rules are the disciplines that make the system pay off. They live in your `MEMORY.md` so the agent reads them every turn.

## The rules

1. **Fact lookup → grep, not Read.** `bash bin/mem grep <pattern>` returns matching lines; `Read` returns the whole file (10–100× more tokens). Default to `grep`. Promote to `Read` only when you need the *surrounding context*, not just the fact.

2. **Need broader context** around a hit → *then* `Read` the file the hit pointed at. Two-step retrieval: locate first, expand only if necessary.

3. **Cross-project question** → load `INDEX.md`. For a question scoped to a single project, skip `INDEX.md` entirely.

4. **System-only question** (settings, skills, harness, MCP — anything *about how the harness works*, not about a project) → skip *all* project memory. Tier zero is for facts about your projects; harness questions don't belong in it.

5. **"What did I work on lately?"** → `bash bin/mem log 20`, not manifest scans. The log is append-only one-line-per-event and exists exactly to answer this without paying for L1.

## Loading order

When a turn begins:

1. `MEMORY.md` is already loaded (it's L0).
2. Read `INDEX.md` only if the question is cross-cutting.
3. Project named → `mem grep` first; `Read projects/<name>.md` only if grep didn't cover it.
4. Starting actual work (writing, scripting, deploying) → load relevant `feedback/*.md`.
5. A manifest's "Deep dives" section points at a `details/*.md` for the current sub-task → `Read` that.
6. **Never speculatively load L2.** If a manifest didn't tell you to, don't.

## Why these rules and not others

The temptation, especially for a careful agent, is to "load everything just in case". That is exactly the failure mode tiering exists to prevent. A good rule of thumb:

> If you cannot point at a sentence in `MEMORY.md`, a frontmatter `description:`, or the user's question that *justifies* loading this file — don't.

Memory should make turns cheaper, not more expensive. The discipline above is what turns a directory of markdown into a tiered memory.
