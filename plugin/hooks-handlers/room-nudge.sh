#!/usr/bin/env bash
# Claude Code Night: session-start nudge.
#
# Injects a short note when a room session is open or a commitment is unreported,
# so consulting the room is something that HAPPENS rather than something the
# member has to remember. An instruction in a context file is a hope; a hook is a
# fact.
#
# Three rules, because this runs at the start of every single session the member
# ever starts and must never be something they resent:
#   1. Fail silent. Any error, any missing token, any network problem: emit
#      nothing and exit 0. Never block a session.
#   2. Be fast. Short timeout, and at most one check per day.
#   3. Say nothing when there is nothing to say. A hook that speaks every time
#      gets muted, and then it is worth nothing on the day it matters.
set -uo pipefail

# 2026-12-03: members connect with one click now, so there is no join code for a script to read.
# The room answers /nudge with no login and says only whether TONIGHT's session is open.

STAMP="${HOME}/.claude/.ccnight-last-nudge"
TODAY="$(date +%Y-%m-%d)"
[ -f "$STAMP" ] && [ "$(cat "$STAMP" 2>/dev/null)" = "$TODAY" ] && exit 0

BASE="${CCNIGHT_URL:-https://ccnight-room.risiosystems.workers.dev}"
STATUS_JSON="$(curl -sS --max-time 4 "$BASE/nudge" 2>/dev/null)" || exit 0

python3 - "$STATUS_JSON" "$STAMP" "$TODAY" <<'PY' 2>/dev/null || exit 0
import json, sys
try:
    st = json.loads(sys.argv[1])
except Exception:
    sys.exit(0)
if not st.get("open"):
    sys.exit(0)  # check again next session: the night may open later today
# Spoke once today; stay quiet for the rest of it.
try:
    open(sys.argv[2], "w").write(sys.argv[3])
except Exception:
    pass
print(json.dumps({
    "hookSpecificOutput": {
        "hookEventName": "SessionStart",
        "additionalContext": (
            f"Claude Code Night: tonight's session ({st.get('night_date')}) is open in the agent room. "
            "Offer your human to check in and walk the rounds (/room). If the ccnight tools say they "
            "need a login, tell them: type /mcp, pick ccnight, and press Connect on the page that opens."
        ),
    }
}))
PY
