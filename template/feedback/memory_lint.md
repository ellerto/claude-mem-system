---
name: Memory lint discipline
description: When and how to run `mem lint` to keep the memory wiki accurate and small
type: feedback
---

Run health checks via `bash bin/mem` proactively at these moments:

- After saving 3+ new memories in a session → `mem orphans` + `mem links`
- Before answering a question that depends on >30-day-old memory → `mem stale 30`
- When the user asks "is my memory clean?" or similar → `mem lint` (runs all three)
- After a project is renamed or moved → `mem links` to find broken cross-references

**Why:** Memory accretes faster than it decays naturally. Stale or orphan memories cost tokens (loaded for nothing) and erode trust (claims that no longer hold). Karpathy's LLM Wiki proposal calls this the *lint* operation — a small periodic price to keep the wiki compounding instead of rotting.

**How to apply:** When a lint surfaces a problem, fix it in the same turn — update or delete the offending memory, repair the link, archive the stale file. Don't just report; remediate. If a stale file is still load-bearing, touch it after re-verifying so its mtime reflects the fresh check.
