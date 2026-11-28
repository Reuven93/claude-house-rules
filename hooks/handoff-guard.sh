#!/bin/bash
# Hand-off guard: starting a new chat, moving it out, archiving or staying. Plain bash, no jq. One script, three events:
#   PreToolUse  start_session: refuse a brief that is a builder piece (ROLE: builder / REPORT BACK); an offer card (title only) passes.
#               archive_session (this chat): refused while a started chat is not yet moved out and checked.
#   PostToolUse start_session -> child (+ carry:<handover path>); detach/move/get/list session -> ok; archive (this chat) -> archived;
#               Edit/Write/Bash touching a handovers/ file -> hpath:<path>
#   Stop        started chat not ok -> ask "move it out" again (max 2 send-backs in a row; "Holding: <who> said" passes one turn);
#               then the reply needs "Archiving this chat" or "Staying: <why>"; Staying is refused when the new chat carries on from this chat's own handover.
# State: ${CLAUDE_GUARD_STATE:-$HOME/.claude/guard-state}/handoff-<session>. Helper events (agent_id) are ignored.
in=$(cat)
get() { REPLY=; local r='"'"$1"'"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'; [[ $in =~ $r ]] && REPLY=${BASH_REMATCH[1]}; }
get agent_id; [ -n "$REPLY" ] && exit 0
get hook_event_name; ev=$REPLY
get session_id; sid=${REPLY//[^A-Za-z0-9-]/}; [ -z "$sid" ] && exit 0
d=${CLAUDE_GUARD_STATE:-$HOME/.claude/guard-state}; mkdir -p "$d" 2>/dev/null
rec="$d/handoff-$sid"
has() { grep -qxF -- "$1" "$rec" 2>/dev/null; }
tag() { has "$1" || printf '%s\n' "$1" >> "$rec"; }
untag() { [ -f "$rec" ] && { grep -vxF -- "$1" "$rec" > "$rec.t"; mv "$rec.t" "$rec"; }; }
get tool_name; t=$REPLY
ti=${in#*\"tool_input\"}   # tool arguments only (not the top-level session_id)
START=mcp__ccd_session__start_session; ARCH=mcp__ccd_session_mgmt__archive_session
# a started chat has a real brief; an offer card is title only
isbrief() { local r='"(prompt|brief|initial_message|message|task)"[[:space:]]*:[[:space:]]*"[^"]'; [[ $ti =~ $r ]]; }
# archive of another chat is not "this chat"
isself() { local r='"(session_id|sessionId|id)"[[:space:]]*:[[:space:]]*"([^"]*)"'; [[ $ti =~ $r ]] || return 0; [ "${BASH_REMATCH[2]}" = self ] && return 0; [ "${BASH_REMATCH[2]//[^A-Za-z0-9-]/}" = "$sid" ]; }
HAND=mcp__ccd_session__hand_off_to_session
# a tool_response that reports a refusal or error
iserr() { local x=${in#*\"tool_response\"}; [ "$x" != "$in" ] || return 1; shopt -s nocasematch; local r='refus|error|denied|not allowed|failed'; [[ $x =~ $r ]]; local rc=$?; shopt -u nocasematch; return $rc; }
block() { local m=${1//\\/\\\\}; m=${m//\"/\\\"}; printf '{"decision":"block","reason":"%s"}\n' "$m"; exit 0; }

if [ "$ev" = PreToolUse ]; then
  if [ "$t" = "$START" ] || [ "$t" = "$HAND" ]; then
    if [[ $ti == *"ROLE: builder"* || $ti == *"REPORT BACK"* ]]; then
      echo "A piece of this chat's own task goes to a helper working in the background, not a new chat." >&2; exit 2
    fi
  elif [ "$t" = "$ARCH" ]; then
    if isself && has child && ! has ok; then
      echo "Not yet: a chat you started has not been moved out and checked. Move it to the top level, check it started, then archive this chat." >&2; exit 2
    fi
  fi
  exit 0
fi

if [ "$ev" = PostToolUse ]; then
  case "$t" in
    "$START"|"$HAND")
      [ "$t" = "$START" ] && { isbrief || exit 0; }
      tag child; untag ok
      r='Carry on from[[:space:]]+[`"'"'"']?([^ "\\`'"'"']+)'; [[ $ti =~ $r ]] && tag "carry:${BASH_REMATCH[1]}" ;;
    # ok = moved out and checked: a successful detach of the new chat; get_session only after a refused/failed move
    mcp__ccd_session_mgmt__detach_session|mcp__ccd_sidebar__move_sessions)
      has child || exit 0
      if iserr; then tag moveerr
      elif [ "$t" = mcp__ccd_session_mgmt__detach_session ]; then tag ok; fi ;;
    mcp__ccd_session_mgmt__get_session)
      has child && has moveerr && ! iserr && tag ok ;;
    "$ARCH") isself && tag archived ;;
    Edit|Write|MultiEdit|Bash)
      r='(/[^" ;\\`'"'"']*/handovers/[^" ;\\`'"'"']*\.md)'; [[ $ti =~ $r ]] && tag "hpath:${BASH_REMATCH[1]}" ;;
  esac
  exit 0
fi

[ "$ev" = Stop ] || exit 0
has child || exit 0
has archived && exit 0
get last_assistant_message; m=$REPLY
m=${m//\\\\/$'\001'}; m=${m//\\n/$'\n'}; m=${m//\\\"/\"}; m=${m//$'\001'/\\}
sf="$d/handoff-sends-$sid"; n=0; [ -f "$sf" ] && n=$(cat "$sf")
if ! has ok; then
  if [[ $m == *"Holding: "*" said"* ]] && [ ! -f "$d/handoff-held-$sid" ]; then : > "$d/handoff-held-$sid"; exit 0; fi   # one turn only
  if [ "$n" -lt 2 ]; then echo $((n+1)) > "$sf"; block "A chat you started is not moved out and checked yet. Move it to the top level (its own chat) and check it started, then say 'Archiving this chat' or 'Staying: <why>'."; fi
  rm -f "$sf"; exit 0
fi
rm -f "$sf"
if [[ $m == *"Archiving this chat"* ]]; then tag decided; exit 0; fi
if [[ $m == *"Staying:"* ]]; then
  while IFS= read -r c; do
    p=${c#carry:}; b=${p##*/}
    if has "hpath:$p" || grep -qE "^hpath:.*/${b//./\\.}\$" "$rec" 2>/dev/null; then
      block "The new chat carries on from this chat's own handover (one writer per file), so this chat must archive: finish tidy, clean git status, then archive it. Say 'Archiving this chat'."
    fi
  done < <(grep '^carry:' "$rec" 2>/dev/null)
  tag decided; exit 0
fi
has decided && exit 0
block "One more line needed: 'Archiving this chat' (task done or handed on) or 'Staying: <why>' (this chat still has its own task)."
