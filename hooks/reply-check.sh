#!/bin/bash
# Checks Claude's final reply against the plain-talk and finish rules (house rules 1.6, 1.7, 5, 7; 26/11). Bash only, no jq, no python, no model call.
# One script, two events (registered in settings.json by the owner of that file, not here):
#   PostToolUse (Edit|Write|MultiEdit|NotebookEdit) -> records the edited file path for this chat/turn (state folder, changed-<session>)
#   Stop                                            -> checks the reply; if something is wrong, sends it back ONCE ({"decision":"block"}) so Claude rewrites it
# Checks: (a) banned words outside code, backticks, paths and URLs; (b) too long. (Review-line check removed 29/11/2026.)
#         The record is cleared after every Stop.
# Helper events (agent_id set) are ignored. stop_hook_active true -> never sends back twice.

# ---- easy to edit -------------------------------------------------------------------------------------------------
BANNED='subagents?|compacting|compaction|hooks?|worktrees?|MCP|context window|harness'
# add to BANNED after the rename of "house rules" to "shared rules":  house rules
MAXLINES=15    # more than this many non-empty prose lines (outside code blocks and tables) -> too long
# files that never need a Review line (path patterns, forward slashes)
EXEMPT='/handovers/|/memory/|/\.claude/plans/|/scratchpad/|/tmp/|/ACTIVE\.md$'
# -------------------------------------------------------------------------------------------------------------------
[ $# = 0 ] && [ -n "$CLAUDE_PROJECT_DIR" ] && [ -z "$CLAUDE_CODE_REMOTE" ] && grep -qF "$(basename "$0")\\\" global" "${CLAUDE_USER_SETTINGS:-$HOME/.claude/settings.json}" 2>/dev/null && exit 0  # Mac: the "global" copy in ~/.claude/settings.json runs in every folder, also after a folder move (CLAUDE_PROJECT_DIR keeps the start folder), so this repo copy steps aside. Cloud: no global copy, this one runs.
in=$(cat)  # $(</dev/stdin) reads nothing from the app's pipe on Windows; cat works on both
get() { REPLY=; local r='"'"$1"'"[[:space:]]*:[[:space:]]*"([^"]*)"'; [[ $in =~ $r ]] && REPLY=${BASH_REMATCH[1]}; }
get agent_id; [ -n "$REPLY" ] && exit 0
get hook_event_name; ev=$REPLY
get session_id; sid=${REPLY//[^A-Za-z0-9-]/}; [ -z "$sid" ] && exit 0
d=${CLAUDE_GUARD_STATE:-$HOME/.claude/guard-state}; mkdir -p "$d" 2>/dev/null
rec="$d/changed-$sid"

if [ "$ev" = PostToolUse ]; then
  r='"(file_path|notebook_path)"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
  [[ $in =~ $r ]] || exit 0
  p=${BASH_REMATCH[2]//\\\\//}; p=${p//\\//}   # JSON-escaped backslashes -> forward slashes
  [ -z "$p" ] && exit 0
  grep -qxF -- "$p" "$rec" 2>/dev/null || printf '%s\n' "$p" >> "$rec"
  exit 0
fi
[ "$ev" = Stop ] || exit 0

# ---- Stop ----
changed=; [ -f "$rec" ] && changed=$(cat "$rec")
: > "$rec" 2>/dev/null          # the record covers one turn only
r='"stop_hook_active"[[:space:]]*:[[:space:]]*true'; [[ $in =~ $r ]] && exit 0
r='"last_assistant_message"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'; [[ $in =~ $r ]] || exit 0
m=${BASH_REMATCH[1]}
m=${m//\\\\/$'\001'}; m=${m//\\n/$'\n'}; m=${m//\\r/}; m=${m//\\t/ }; m=${m//\\\"/\"}; m=${m//\\\//\/}; m=${m//$'\001'/\\}

# prose = reply without fenced code blocks; plain = prose without `inline code`, URLs and paths
prose=$(printf '%s\n' "$m" | awk '/^[[:space:]]*```/ {f=!f; next} !f')
plain=$(printf '%s\n' "$prose" | sed -E 's/`[^`]*`//g; s#[A-Za-z][A-Za-z0-9+.-]*://[^[:space:]]*##g; s#[^[:space:]]*[/\\][^[:space:]]*##g')
reasons=()

# a. banned words
bad=$(printf '%s\n' "$plain" | grep -Eiow "$BANNED" | tr 'A-Z' 'a-z' | sort -u | tr '\n' ',' | sed 's/,$//; s/,/, /g')
[ -n "$bad" ] && reasons+=("Plain words only: rewrite without these terms: $bad (say 'a helper working in the background', 'clear out old conversation', 'automatic check', etc.).")

# b. length (tables and blank lines do not count)
n=$(printf '%s\n' "$prose" | grep -Ev '^[[:space:]]*$|^[[:space:]]*\|' | wc -l | tr -d ' ')
skip=
printf '%s\n' "$m" | grep -Eiq '^[[:space:]]*(\*\*)?Review:|^[[:space:]]*\|.*start group' && skip=1   # relayed plan or review: long on purpose
get transcript_path; tp=$REPLY
if [ -z "$skip" ] && [ -n "$tp" ] && [ -f "$tp" ]; then   # last real user prompt asks for detail
  # Reuven's own typed message: only lines whose origin kind is human; not tool results, not isMeta. Word match on the message text only.
  lu=$(grep '"type":"user"' "$tp" 2>/dev/null | grep -F '"origin":{"kind":"human"' | grep -v 'tool_use_id' | grep -v '"isMeta":true' | tail -1)
  printf '%s\n' "$lu" | grep -Eo '"content":"([^"\\]|\\.)*"' | head -1 | grep -Eiqw 'full|detail|review|explain' && skip=1
fi
[ -z "$skip" ] && [ "${n:-0}" -gt "$MAXLINES" ] && reasons+=("Too long ($n lines): 1-3 lines unless asked for detail. Shorten it.")

[ ${#reasons[@]} -eq 0 ] && exit 0
msg=; for x in "${reasons[@]}"; do msg="$msg$x "; done
msg=${msg% }; msg=${msg//\\/\\\\}; msg=${msg//\"/\\\"}
printf '{"decision":"block","reason":"%s"}\n' "$msg"
exit 0
