---
name: Project folder structure convention
description: Standard folder layout for projects — knowledge dirs with dates, session work dirs with dates and subjects
type: feedback
---

All projects should follow this folder structure:

```
project_root/
├── history.md                          # session log; append per session
├── knowledge/
│   └── YYYYMMDD_<topic>/               # date + topic of knowledge insertion
└── YYYYMMDD_<subject>/                 # session work dir with date + subject
```

**Why:** A consistent structure across projects makes it easy for both human and agent to navigate in future sessions. Knowledge inputs are separated from work products. Dates make chronological ordering obvious without a separate manifest.

**How to apply:** When starting work on any project, create a `YYYYMMDD_<subject>` directory in the project root for outputs, scripts, and notes. Knowledge inputs (papers, datasets, briefs) go under `knowledge/YYYYMMDD_<topic>/`. Always update the project root's `history.md` with a one-line pointer at the new session folder.
