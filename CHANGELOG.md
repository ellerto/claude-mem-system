# Changelog

All notable changes to `claude-mem-system` will be documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow [SemVer](https://semver.org/).

## [Unreleased]

### Changed — load less context (2026-12-06)
- `/session` step 6 reads the project manifest and the tail of the prior `history.md` only. A
  `feedback/*.md` rule opens only when its one-line hook in `MEMORY.md` matches the task.
- New hook `thread_context_on_start.py` (`SessionStart`, resume/clear/compact) re-injects the active
  thread in at most 1500 characters.
- New hook `log_memory_reads.py` (`PostToolUse`, `Read`) logs memory reads, so unused rules can be retired.
- `settings.example.json` now includes both hooks and `autoMemoryDirectory`, which makes every
  working folder load the same memory.

### Added — `mem size`, and `[[name]]` links count as links (2026-12-06)
- `mem size` reports `MEMORY.md` bytes and lines. It warns above 15 KB or 180 lines
  (`MEM_L0_MAX_BYTES`, `MEM_L0_MAX_LINES`). Claude Code loads only the first 200 lines or 25 KB of
  `MEMORY.md`, so text past that cap silently drops out of every session. `mem lint` runs it first.
- `mem orphans` accepts `[[name]]` wikilinks (name = file stem) as well as `(path.md)` links. In one
  real index, switching to `[[name]]` cut the size from 19.5 KB to 14.0 KB.
- `mem links` reports a `[[name]]` in `MEMORY.md` or `INDEX.md` that matches no file. Elsewhere an
  unmatched `[[name]]` can mark a memory still to be written, so it is not reported.

### Fixed — `mem grep` could report a failed search as "no matches" (2026-12-01)
- Leading flags (`-i`, `-w`, `-F`) now pass through. Before, `mem grep -i X dir` made `-i` the
  pattern and `X` the folder; it worked only by accident, and `-E` broke it.
- A search error (exit 2) now prints `search FAILED` and exits 2 instead of `(no matches)`.
- A pattern containing `\|` gets a note: the pattern is a regex, so alternation is `a|b`.
- `-e` and `--` protect patterns and folders that start with `-`.

### Changed — the working unit is a **thread**, not a session
- **`claude-code/skills/session/SKILL.md`** rewritten around threads: a topic worked to resolution,
  which may span days and may sit parked. `/session <topic>` now **resumes** an existing
  `open`/`waiting` thread in place instead of minting a second dated folder for the same topic.
  Adds `--new`, `done <topic>`, a concurrency guard, and a thread lifecycle (`open | waiting | done`
  with `waiting_on:`). The folder convention `YYYYMMDD_<topic>/` is unchanged — the date is now
  explicitly the thread's *first-start* date.
- **`claude-code/hooks/append_session_history.sh`**: reads a **per-terminal** marker at
  `session-env/<session-id>/thread.json` instead of the single global `current.json`, with a
  parent-PID-chain fallback so `/clear` keeps working. The PID match is guarded against pid reuse:
  a marker written before its matched process started is ignored. Turn trailers are now **rewritten
  in place** rather than appended, and the file is replaced atomically.
  *This fixes the bug where two terminals logged into one `history.md`.*

### Added
- **`bin/threads`** — the board: `ls` (open + waiting, stalest first), `waiting`, `prune`, `whoami`.
  Parses project roots out of `SKILL.md` so that table stays the single source of truth.

### Fixed
- **`bin/mem lint` stopped after its first section whenever anything was stale.** `mem stale` ended
  its branch on a bare `[[ $found -eq 0 ]] && echo ...`, which under `set -e` returns 1 exactly when
  files *were* found, and `lint` called it without `|| true`. The orphans and broken-links checks
  were therefore skipped precisely when the corpus needed attention. Both sides fixed.
- **`bin/mem orphans` false negative.** Link targets were harvested from every `.md` including
  `log.md`. Because log entries routinely name files in parentheses, simply *logging about* an
  orphaned file marked it "linked" and hid it from the report. `log.md` is now excluded from the
  harvest — it is append-only prose, never a link source.

### Migration
- Delete `~/.claude/session-env/current.json` after updating both the skill and the hook.
- Existing thread folders need no migration. Folders without a `state:` key are classified `legacy`
  and stay off the board.
- `docs/frontmatter-schema.md` now documents the nested `metadata:` contract (matching Claude Code's
  native file-based memory) and `name` as the filename stem, so `[[wiki-links]]` resolve.

## [0.1.0] — 2026-05-06

Initial public extraction of the tiered LLM memory system.

### Included
- **Architecture docs** (`docs/`): tier model (L0/L0.5/L1/L2), retrieval discipline, frontmatter schema, hooks-and-skills wiring, installation guide.
- **`bin/mem`** helper: 9 subcommands (`grep`, `show`, `ls`, `stale`, `orphans`, `links`, `log`, `add-log`, `lint`) for token-efficient retrieval and memory hygiene.
- **`template/`** skeleton: empty `MEMORY.md`, `INDEX.md`, `log.md` and three generic feedback rules (`project_structure`, `memory_lint`, `mermaid_diagrams`) ready to drop into a new memory directory.
- **Claude Code wiring** (`claude-code/`): `/session` skill, `append_session_history.sh` Stop hook, and a minimal `settings.example.json`.
- **Attributions** to Karpathy's LLM Wiki proposal, TurboQuant, and mempalace.
- **`examples/example-project.md`**: a fictional `weather-station-fleet` manifest showing the project-page pattern.
