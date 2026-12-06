#!/usr/bin/env python3
"""PostToolUse hook (matcher: Read): log each memory file that Claude reads.

Answers "which rules and manifests are actually used?", so unused ones can be merged or
retired and the always-loaded index stays small. It writes one TSV line per read to
~/.claude/logs/memory-reads.tsv and prints nothing, so it adds no context.
Summary: cut -f3 ~/.claude/logs/memory-reads.tsv | sort | uniq -c | sort -rn
ponytail: sees only the Read tool; files read via Bash (cat, mem show) are not counted.
"""
import datetime
import json
import os
import sys

LOG = os.path.expanduser("~/.claude/logs/memory-reads.tsv")


def main():
    data = json.load(sys.stdin)
    path = str((data.get("tool_input") or {}).get("file_path") or "")
    i = path.find("/memory/")
    if i < 0 or not path.endswith(".md"):
        return
    os.makedirs(os.path.dirname(LOG), exist_ok=True)
    with open(LOG, "a", encoding="utf-8") as f:
        f.write("%s\t%s\t%s\n" % (datetime.datetime.now().isoformat(timespec="seconds"),
                                  str(data.get("session_id") or "")[:8], path[i + 8:]))


if __name__ == "__main__":
    try:
        main()
    except Exception:
        pass
    sys.exit(0)
