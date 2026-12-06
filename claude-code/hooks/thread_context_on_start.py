#!/usr/bin/env python3
"""SessionStart hook (matcher: resume|clear|compact): re-inject the active thread's state.

After /clear, a resume or a compaction, the model has lost the thread it was working on. This
hook finds the terminal's thread marker and injects a short block: the thread folder, its
state, waiting_on, and the last Timeline lines of its history.md. It replaces hand-written
"resume prompts".

Marker resolution, as in append_session_history.sh:
  1. ~/.claude/session-env/<session_id>/thread.json
  2. a marker whose claude_pid is an ancestor of this hook (keeps /clear working, because
     /clear starts a new session id in the same process)
Kept small on purpose (<= MAX_CHARS): this text enters the context window.
Every failure path exits 0 with no output. A history file on a slow network share is read
with a timeout, so a dead mount cannot hang session start.
"""
import glob
import json
import os
import subprocess
import sys

ENV_DIR = os.path.expanduser("~/.claude/session-env")
MAX_CHARS = 1500
TAIL_LINES = 40


def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            m = json.load(f)
        return m if isinstance(m, dict) else None
    except Exception:
        return None


def ancestors(pid, cap=8):
    out = []
    for _ in range(cap):
        try:
            with open("/proc/%d/stat" % pid, encoding="utf-8") as f:
                data = f.read()
            pid = int(data[data.rindex(")") + 2:].split()[1])
        except Exception:
            break
        if pid <= 1:
            break
        out.append(pid)
    return out


def find_marker(sid):
    if sid:
        m = load(os.path.join(ENV_DIR, sid, "thread.json"))
        if m:
            return m
    chain = set(ancestors(os.getpid()))
    best, best_mtime = None, -1.0
    for p in glob.glob(os.path.join(ENV_DIR, "*", "thread.json")):
        m = load(p)
        try:
            if m and int(m.get("claude_pid")) in chain and os.path.getmtime(p) > best_mtime:
                best, best_mtime = m, os.path.getmtime(p)
        except Exception:
            continue
    return best


def read_tail(path):
    try:
        r = subprocess.run(["tail", "-n", str(TAIL_LINES), path], capture_output=True,
                           text=True, timeout=3)
        return r.stdout if r.returncode == 0 else ""
    except Exception:
        return ""


def read_head(path, n=12):
    try:
        r = subprocess.run(["head", "-n", str(n), path], capture_output=True, text=True,
                           timeout=3)
        return r.stdout if r.returncode == 0 else ""
    except Exception:
        return ""


def main():
    data = json.load(sys.stdin)
    if data.get("source") not in ("resume", "clear", "compact"):
        return
    m = find_marker(str(data.get("session_id") or ""))
    if not m or not m.get("history_path"):
        return
    hist = m["history_path"]
    head = read_head(hist)
    state = waiting = ""
    for line in head.splitlines():
        if line.startswith("state:"):
            state = line.split(":", 1)[1].split("#")[0].strip()
        elif line.startswith("waiting_on:"):
            waiting = line.split(":", 1)[1].strip()
    if state == "done":
        return
    # "turn end" lines are timestamps written by the Stop hook; they carry no content.
    lines = [l for l in read_tail(hist).splitlines() if l.strip() and "— turn end" not in l]
    body = "\n".join(lines)
    if len(body) > MAX_CHARS:
        body = "…" + body[-MAX_CHARS:]
    msg = ("[thread] Active thread: %s (state: %s%s). History: %s\nRecent timeline:\n%s"
           % (m.get("topic") or "?", state or "?",
              "; waiting on: " + waiting if waiting else "", hist, body or "(empty)"))
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "SessionStart",
                                             "additionalContext": msg}}))


if __name__ == "__main__":
    try:
        main()
    except Exception:
        pass
    sys.exit(0)
