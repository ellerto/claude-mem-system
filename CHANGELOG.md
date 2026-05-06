# Changelog

All notable changes to `claude-mem-system` will be documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow [SemVer](https://semver.org/).

## [0.1.0] — 2026-05-06

Initial public extraction of the tiered LLM memory system.

### Included
- **Architecture docs** (`docs/`): tier model (L0/L0.5/L1/L2), retrieval discipline, frontmatter schema, hooks-and-skills wiring, installation guide.
- **`bin/mem`** helper: 9 subcommands (`grep`, `show`, `ls`, `stale`, `orphans`, `links`, `log`, `add-log`, `lint`) for token-efficient retrieval and memory hygiene.
- **`template/`** skeleton: empty `MEMORY.md`, `INDEX.md`, `log.md` and three generic feedback rules (`project_structure`, `memory_lint`, `mermaid_diagrams`) ready to drop into a new memory directory.
- **Claude Code wiring** (`claude-code/`): `/session` skill, `append_session_history.sh` Stop hook, and a minimal `settings.example.json`.
- **Attributions** to Karpathy's LLM Wiki proposal, TurboQuant, and mempalace.
- **`examples/example-project.md`**: a fictional `weather-station-fleet` manifest showing the project-page pattern.
