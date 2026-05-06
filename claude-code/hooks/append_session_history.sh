#!/usr/bin/env bash
# Stop hook — silently appends a turn marker to the active session's history.md.
# No-ops if no session is registered. Exits 0 on any error to avoid disrupting Claude.
set +e

MARKER="$HOME/.claude/session-env/current.json"

# No active session → silent no-op.
[ -f "$MARKER" ] || exit 0

# Read JSON from stdin (Claude Code Stop hook payload). We don't strictly need it,
# but draining stdin avoids SIGPIPE on the caller.
INPUT="$(cat 2>/dev/null)"
SESSION_ID="$(printf '%s' "$INPUT" | python3 -c 'import sys,json
try: print(json.load(sys.stdin).get("session_id","")[:8])
except: print("")' 2>/dev/null)"

# Extract history_path from marker JSON.
HISTORY_PATH="$(python3 -c 'import json,os,sys
try:
    m=json.load(open(os.path.expanduser("~/.claude/session-env/current.json")))
    print(m.get("history_path",""))
except: print("")' 2>/dev/null)"

[ -n "$HISTORY_PATH" ] || exit 0
[ -f "$HISTORY_PATH" ] || exit 0

STAMP="$(date '+%H:%M')"
# Minimal trailer. The agent should write substantive entries itself during the turn.
# This just proves turns happened + lets you grep for session_id if debugging.
printf -- '- %s — turn end%s\n' "$STAMP" "${SESSION_ID:+ (sid:$SESSION_ID)}" >> "$HISTORY_PATH"

exit 0
