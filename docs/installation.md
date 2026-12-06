# Installation

Six steps. The first three set up the memory itself; steps 4–6 wire it into Claude Code so sessions and turn-trailing happen automatically.

## 1. Pick a memory directory

Choose where the memory lives. For Claude Code, the natural home is under your project's Claude data directory:

```bash
MEM=~/.claude/projects/<your-project-id>/memory
```

Any directory works — the `bin/mem` helper finds the memory root by walking up from its own path. If you keep the directory outside `~/.claude`, set `MEM_DIR=<path>` in your shell when you call `mem`.

## 2. Drop in the template skeleton

From a clone of `claude-mem-system`:

```bash
mkdir -p "$MEM"/bin
cp -r template/. "$MEM"/
cp bin/mem "$MEM"/bin/mem
chmod +x "$MEM"/bin/mem
```

You should now have:

```
$MEM/
├── MEMORY.md              (L0 index — placeholder; you'll fill it)
├── INDEX.md               (cross-cutting map — placeholder)
├── log.md                 (empty, ready for mem add-log)
├── README.md              (instance-level intro)
├── bin/mem                (the helper)
├── projects/              (empty, .gitkeep)
├── shared/                (empty, .gitkeep)
├── reference/             (empty, .gitkeep)
├── details/               (empty, .gitkeep)
└── feedback/
    ├── project_structure.md
    ├── memory_lint.md
    └── mermaid_diagrams.md
```

## 3. Sanity-check the install

```bash
cd "$MEM"
bash bin/mem ls          # should list the three feedback rules
bash bin/mem lint        # should report only intentional .gitkeep orphans
bash bin/mem add-log "memory installed"
bash bin/mem log 5
```

If `mem ls` shows `(no description)` for a file, the frontmatter is malformed — fix it before continuing.

## 4. Wire the `/session` skill

```bash
mkdir -p ~/.claude/skills/session
cp claude-code/skills/session/SKILL.md ~/.claude/skills/session/SKILL.md
```

Open `~/.claude/skills/session/SKILL.md` and edit the **Projects** table to list your own project names and roots. The shipped table is generic; the agent uses it to map a `<project>` argument to a filesystem path.

## 5. Wire the Stop hook

```bash
mkdir -p ~/.claude/hooks ~/.claude/session-env ~/.claude/bin
cp claude-code/hooks/append_session_history.sh ~/.claude/hooks/
cp claude-code/hooks/thread_context_on_start.py claude-code/hooks/log_memory_reads.py ~/.claude/hooks/
cp bin/threads ~/.claude/bin/
chmod +x ~/.claude/hooks/append_session_history.sh ~/.claude/hooks/thread_context_on_start.py ~/.claude/hooks/log_memory_reads.py ~/.claude/bin/threads
```

`threads` is the board (`ls`, `waiting`, `prune`, `whoami`). It reads project roots straight out of
`~/.claude/skills/session/SKILL.md`, so there is nothing extra to configure.

Then merge the `hooks` block and the `autoMemoryDirectory` setting from `claude-code/settings.example.json` into your existing `~/.claude/settings.json`. The example looks like:

```json
{
  "hooks": {
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "/home/<you>/.claude/hooks/append_session_history.sh"
          }
        ]
      }
    ],
    "SessionStart": [
      {
        "matcher": "^(resume|clear|compact)$",
        "hooks": [
          {
            "type": "command",
            "command": "python3 /home/<you>/.claude/hooks/thread_context_on_start.py",
            "timeout": 10
          }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "^Read$",
        "hooks": [
          {
            "type": "command",
            "command": "python3 /home/<you>/.claude/hooks/log_memory_reads.py",
            "timeout": 5
          }
        ]
      }
    ]
  },
  "autoMemoryDirectory": "~/.claude/projects/<key>/memory"
}
```

`autoMemoryDirectory` points Claude Code at one memory folder. Without it, Claude Code keys memory by git root or launch folder, so a session started in another folder shows an empty memory. Replace `<key>` with your project key.

Replace `/home/<you>` with your own home path. **Do not** overwrite `settings.json` — merge.

## 6. Start your first session

```
/session <project> bootstrap
```

The skill will:

- create `<project_root>/<YYYYMMDD>_bootstrap/`,
- seed `history.md` with `state: open`,
- write `~/.claude/session-env/<session-id>/thread.json`,
- read `projects/<project>.md` (creating it on the fly if absent),
- read the tail of the project's prior `history.md`,
- open `feedback/*.md` rules only when their `MEMORY.md` hook line matches the task,
- ask you what the goal of the session is.

After the first session, the `history.md` should have a `- HH:MM — turn end` line appended for every turn — that confirms the hook is wired correctly.

## Maintenance cadence

- **After a session that produced 3+ new memory entries** → `bash bin/mem orphans` and `bash bin/mem links`. Fix any new orphans by linking them from a manifest, or delete them.
- **Monthly** → `bash bin/mem lint`. Address stale claims (`mem stale 90`) by either re-verifying and touching the file, or rewriting it.
- **Before answering a question that depends on a >30-day-old memory** → `bash bin/mem stale 30` and re-verify in the live code before quoting the memory as fact.

The `feedback/memory_lint.md` rule that ships in `template/` makes this cadence visible to the agent itself, so it nudges you when appropriate.

## Troubleshooting

- **`mem ls` shows nothing** → you're outside `$MEM`. Either `cd $MEM` or set `MEM_DIR=$MEM` in your shell.
- **Stop hook doesn't append** → run `threads whoami`. If it reports no marker, the `/session` skill never registered one; if it prints a marker, check that `history_path` inside it points at a real file. The hook silently no-ops in either failure case.
- **Two terminals writing to one `history.md`** → you are on the old single-`current.json` marker. Delete `~/.claude/session-env/current.json` and re-copy both the skill and the hook; the current pair uses one marker per terminal.
- **`/session` skill doesn't run** → confirm the file is at `~/.claude/skills/session/SKILL.md` (not `~/.claude/skills/SKILL.md` or similar) and restart your Claude Code session.
- **`mem orphans` reports your `MEMORY.md`** → it shouldn't; if it does, the helper has been invoked from the wrong directory. `cd` to the memory root and try again.
