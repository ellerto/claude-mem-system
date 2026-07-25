#!/usr/bin/env bash
# Stop hook — silently refreshes a turn marker in the active *thread's* history.md.
#
# Marker resolution (first hit wins, no-op if all miss):
#   1. ~/.claude/session-env/<session_id from stdin>/thread.json   — the normal path
#   2. PID chain: walk this hook's ancestors (cap 6) and match a marker's claude_pid
#      — this is what keeps /clear safe, since $CLAUDE_CODE_SESSION_ID is fixed at
#        process launch and may go stale while the terminal persists
#   3. no-op
#
# Only ONE turn-end line is kept at the tail of history.md: a repeat turn rewrites
# its timestamp instead of appending, so the hook never buries Claude's own entries.
#
# Exits 0 on any error to avoid disrupting Claude.
set +e

INPUT="$(cat 2>/dev/null)"

printf '%s' "$INPUT" | python3 -c '
import glob, json, os, re, sys, time

ENV_DIR = os.path.expanduser("~/.claude/session-env")

def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            m = json.load(f)
        return m if isinstance(m, dict) else None
    except Exception:
        return None

def stat_fields(pid):
    # comm (field 2) may contain spaces or parens, so split after the LAST ")".
    # Returned list is 0-based from field 3, i.e. field N is fields[N-3].
    try:
        with open("/proc/%d/stat" % pid, encoding="utf-8") as f:
            data = f.read()
        return data[data.rindex(")") + 2:].split()
    except Exception:
        return None

def ppid_of(pid):
    f = stat_fields(pid)                       # field 4
    return int(f[1]) if f else None

def proc_start_epoch(pid):
    """When this pid started, as a unix timestamp. Guards against PID reuse."""
    f = stat_fields(pid)                       # field 22 = starttime, in ticks since boot
    if not f:
        return None
    try:
        with open("/proc/stat", encoding="utf-8") as fh:
            btime = next(int(l.split()[1]) for l in fh if l.startswith("btime "))
        return btime + int(f[19]) / os.sysconf("SC_CLK_TCK")
    except Exception:
        return None

sid = ""
try:
    sid = (json.load(sys.stdin) or {}).get("session_id", "") or ""
except Exception:
    pass

marker = None

# 1. session id from stdin
if sid:
    marker = load(os.path.join(ENV_DIR, sid, "thread.json"))

# 2. PID-chain fallback
if marker is None:
    by_pid = {}
    for p in glob.glob(os.path.join(ENV_DIR, "*", "thread.json")):
        m = load(p)
        try:
            cp = int(m.get("claude_pid"))
        except Exception:
            continue
        try:
            mt = os.path.getmtime(p)
        except OSError:
            mt = 0
        # same terminal may hold several markers (e.g. after /clear) — newest wins
        if cp not in by_pid or mt > by_pid[cp][0]:
            by_pid[cp] = (mt, m)
    if by_pid:
        pid = os.getpid()
        for _ in range(6):
            pid = ppid_of(pid)
            if not pid or pid <= 1:
                break
            if pid in by_pid:
                mtime, m = by_pid[pid]
                started = proc_start_epoch(pid)
                # A marker older than the process cannot belong to it — that is a recycled
                # pid whose real owner is dead. Skip it rather than log to the wrong thread.
                if started is None or mtime >= started:
                    marker = m
                    break

# 3. no-op
if not marker:
    sys.exit(0)

hp = marker.get("history_path", "")
if not hp or not os.path.isfile(hp):
    sys.exit(0)

line = "- %s — turn end%s" % (time.strftime("%H:%M"), " (sid:%s)" % sid[:8] if sid else "")

try:
    with open(hp, encoding="utf-8") as f:
        text = f.read()
except Exception:
    sys.exit(0)

lines = text.split("\n")
i = len(lines) - 1
while i >= 0 and not lines[i].strip():
    i -= 1

if i >= 0 and re.match(r"^- \d{2}:\d{2} — turn end", lines[i]):
    lines[i] = line                       # dedupe: refresh the existing trailer
    new = "\n".join(lines)
else:
    sep = "" if (not text or text.endswith("\n")) else "\n"
    new = text + sep + line + "\n"

try:
    tmp = hp + ".hooktmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(new)
    os.replace(tmp, hp)
except Exception:
    try:
        os.unlink(tmp)
    except Exception:
        pass
' 2>/dev/null

exit 0
