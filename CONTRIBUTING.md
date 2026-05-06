# Contributing

This repository ships **scaffolding**, not domain content. The `template/` directory and the `examples/` directory must stay generic; PRs that add real project memories, real people's names, real hostnames, real credentials, or real organisational details will be closed.

## What belongs here

- Improvements to the tier model, retrieval rules, or token-efficiency arguments in `docs/`.
- Bug fixes, new subcommands, or cross-platform fixes in `bin/mem`.
- Tightenings of the frontmatter schema (with a migration note in the same PR).
- Better Claude Code integration: clearer `/session` skill, more robust hooks, additional `settings.example.json` patterns.
- Sanitised, fictional examples that show patterns without leaking anyone's actual work.

## What does not belong here

- Real project manifests, user diaries, organisational maps, or anything you would not be willing to publish under your own name.
- Binary data (`.csv`, `.parquet`, `.pkl`, `.xlsx`, `.h5`, …) — see `.gitignore`. Documentation lives in markdown.
- Project-specific behavioural rules (e.g. "feature X must match across model A and model B"). Those belong in your own downstream copy under `feedback/`, not upstream.

## Hygiene checks before opening a PR

From the repo root:

```bash
# 1. Lint the template — should report only intentional .gitkeep orphans.
MEM_DIR="$PWD/template" bash bin/mem lint

# 2. Identity sweep — adapt the pattern to your own real names, then
#    confirm zero hits before opening the PR.
grep -riIE -- "<your-name>|<your-org-domain>|<project-a>|<project-b>" .
```

## Lineage

Improvements that build on the inspirations cited in `ATTRIBUTIONS.md` (Karpathy's LLM Wiki, TurboQuant, mempalace) should keep the citation chain visible. If you bring in an idea from a fourth source, add it to `ATTRIBUTIONS.md` in the same PR.
