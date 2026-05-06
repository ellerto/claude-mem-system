# Attributions

`claude-mem-system` is an integration of three independent ideas. Credit where due, and a note on why none of them constrain this repo's MIT license.

## 1. Andrej Karpathy — LLM Wiki proposal (core inspiration)

Source: <https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f>

Karpathy proposes treating LLM-readable knowledge as a *persistent, compounding artifact*: small linked markdown files, organised so an LLM can ingest, query, and lint the wiki cheaply over many sessions. The three operations he names — **ingest**, **query**, **lint** — are the operations `bin/mem` implements. The append-only `log.md`, the bias toward grep-over-Read, and the periodic `mem lint` cadence all trace directly to this proposal.

Karpathy's gist is prose, not code. There is no upstream license to comply with; we cite it as an idea framework and add the URL above so readers can read the original.

## 2. TurboQuant (compress-to-essentials principle)

Source: <https://github.com/0xSero/turboquant> · License: GPL-3.0 · Paper: arXiv:2504.19874 (ICLR 2026)

TurboQuant is a KV-cache compression system for LLM inference: it preserves the most decision-relevant information while dramatically reducing storage, so more tokens fit in the same VRAM. We borrow the *principle* — **compress to essentials, decode on demand** — and apply it to the memory layout: an always-loaded L0 index that's small enough to never hurt, with deeper tiers materialised only when a question actually needs them.

We do not use any TurboQuant code, prose, or distinctive phrasing. GPL-3.0 governs the TurboQuant *implementation*, not the design principle. Citing the principle does not make this repo a derivative work, so MIT applies here without conflict.

## 3. mempalace (convergent prior art)

Source: <https://github.com/mempalace/mempalace> · License: MIT

mempalace is an open-source AI memory system organised around a **palace metaphor** (wings / rooms / drawers) with semantic search backed by a vector store, MCP tools, Claude Code auto-save hooks, and agent-diary support. We acknowledge it as **convergent prior work** — independent solution to the same problem space, with a different metaphor and a different storage model.

`claude-mem-system` does not reuse mempalace's code, vocabulary (no wings/rooms/drawers here — we use numbered tiers and the wiki framing), or vector-store backend. mempalace is MIT-licensed, the same as this repo, so the two are interoperable from a licensing standpoint if anyone wants to bridge them later.

## Summary of license posture

This repository is MIT (see `LICENSE`). None of the three works above transfers a license obligation onto this repo:

- Karpathy's gist is a prose proposal, not code.
- TurboQuant is GPL-3.0 *for its implementation*; we cite the principle only.
- mempalace is MIT, fully compatible.
