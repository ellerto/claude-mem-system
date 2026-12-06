# Architecture

`claude-mem-system` is a tiered markdown wiki. The shape of the system is the answer to a single question: *what is the smallest amount of memory we can load on every turn, and still know where to find anything?*

## Why tiered

A flat memory directory loads everything every turn. With ~30 files at ~2 KB each, that is ~60 KB of context burned before the user has even spoken. Most of those bytes are irrelevant to the current question.

Tiered memory pays a small fixed cost (the index) to make the rest of the corpus *retrievable on demand* rather than *loaded by default*. The trade is excellent: a ~5 KB always-loaded baseline plus ~1 KB per relevant project beats a flat 60 KB on almost every focused turn.

Borrowing TurboQuant's framing: *compress to essentials, decode on demand*. The L0 index is the compressed essentials; the deeper tiers decode only when a question requires them.

## Tiers

| Tier | What it holds | Loaded when | Typical size |
|---|---|---|---|
| **L0** — `MEMORY.md` | One-line pointer index for every L1 entry, plus the retrieval-discipline rules. | Always — every turn. | ~50 lines, ~3–5 KB |
| **L0.5** — `INDEX.md`, `log.md` | Cross-cutting topic map; append-only event log. | When the question spans projects (`INDEX.md`) or asks "what did I work on lately" (`log.md`). | Each ~1–3 KB |
| **L1** — `projects/<name>.md`, `shared/*.md`, `feedback/*.md`, `reference/*.md` | Per-project manifests, cross-project knowledge, behavioural rules, small pointer pages. | When a project is named, or, for `feedback/*`, when a rule's one-line hook in `MEMORY.md` matches the task. | ~30–60 lines each |
| **L2** — `details/*.md` | Deep technical dives, post-mortems, narrative session histories. | Only when a manifest's "Deep dives" section explicitly points at the file. | Larger; not bounded |

Claude Code loads only the first 200 lines or 25 KB of `MEMORY.md`; anything past that silently drops out. Keep L0 well under the cap: `mem size` reports bytes and lines and warns at 15 KB or 180 lines. Use `[[name]]` links in the index; they are shorter than `[name](path.md)`.

The boundary between tiers is *who's allowed to load it*, not *how much it weighs*. L2 files can be small; they're still L2 if no manifest links them. L1 files can be longer than L0; they're still L1 if `MEMORY.md` lists them.

## Token math

Concrete numbers from the personal instance this repo was extracted from:

- `Read` of a 60-line manifest: ~500 tokens.
- `mem grep <term>` returning 3 matching lines: <50 tokens.
- Full L0 + L0.5 baseline: ~5 KB ≈ 1 200 tokens.
- Loading every project manifest *and* every detail page (the flat-memory anti-pattern): ~60 KB ≈ 15 000 tokens.

A focused turn that loads only L0 plus one project manifest spends ~1 700 tokens on memory; the same turn under flat-load spends ~15 000. The 75% reduction figure cited in earlier prose comes from comparing realistic focused turns under both schemes.

## How this maps onto Karpathy's three layers

Karpathy's proposal does prescribe a structure, but a different one — three **layers**, not numbered tiers:

1. **Raw sources** — immutable documents the wiki was derived from (papers, briefs, transcripts).
2. **The wiki** — small linked markdown the LLM maintains.
3. **The schema** — the configuration file (e.g. `CLAUDE.md`) that tells the LLM how to behave as a wiki maintainer.

Our system is a specialisation of that "wiki" layer. The L0/L0.5/L1/L2 numbering is *our* refinement for multi-project work; it does not appear in Karpathy's gist. Our schema layer maps onto the `feedback/` folder plus the `/session` skill — the rules and rituals that make the LLM a disciplined maintainer rather than an ad-hoc writer.

Likewise, TurboQuant does not prescribe four tiers. It prescribes *compression with on-demand decode*. Four tiers happens to be where the trade-off lands well in practice; if you find that two tiers are enough for your situation, that is still in the spirit of the original.

## Helper: `bin/mem`

The script at `bin/mem` implements Karpathy's three operations (and a few hygiene utilities):

| Subcommand | Purpose |
|---|---|
| `mem grep <pattern> [type]` | Query: ripgrep across memory; **prefer over Read for facts**. |
| `mem show <name>` | Query: cat the first file matching `*<name>*.md`. |
| `mem ls [type]` | Index: list memories with their `description:` frontmatter. |
| `mem stale [days]` | Lint: files with mtime older than N days (default 90). |
| `mem orphans` | Lint: files not linked from any other memory file. |
| `mem links` | Lint: broken markdown cross-links. |
| `mem log [n]` | Query: tail recent log entries. |
| `mem add-log <text>` | Ingest: append a timestamped one-liner to `log.md`. |
| `mem lint` | Lint: run `stale` + `orphans` + `links` together. |

See [`retrieval-discipline.md`](retrieval-discipline.md) for the rules an LLM should follow when using these.
