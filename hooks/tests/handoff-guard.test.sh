#!/bin/bash
# Tests for handoff-guard.sh. Run: bash hooks/tests/handoff-guard.test.sh
H=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d 2>/dev/null || mktemp -d -t hg)
export CLAUDE_GUARD_STATE="$T/state"; mkdir -p "$CLAUDE_GUARD_STATE"
pass=0 fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $1"; }
S=s1; ST=mcp__ccd_session__start_session; AR=mcp__ccd_session_mgmt__archive_session
run() { printf '%s' "$1" | bash "$H/handoff-guard.sh" 2>"$T/err" >"$T/out"; echo $?; }
pre()  { printf '{"session_id":"%s","hook_event_name":"PreToolUse","tool_name":"%s","tool_input":{%s}}' "$S" "$1" "$2"; }
post() { printf '{"session_id":"%s","hook_event_name":"PostToolUse","tool_name":"%s","tool_input":{%s},"tool_response":"ok"}' "$S" "$1" "$2"; }
stop() { printf '{"session_id":"%s","hook_event_name":"Stop","last_assistant_message":"%s"}' "$S" "$1"; }
exp() { [ "$(run "$3")" = "$2" ] && ok || bad "$1 (got $(cat "$T/out" "$T/err" | head -c 200))"; }
blocked() { grep -q '"decision":"block"' "$T/out" && ok || bad "$1 not blocked"; }
passed()  { [ ! -s "$T/out" ] && ok || bad "$1 should pass: $(head -c 150 "$T/out")"; }
reset() { rm -rf "$CLAUDE_GUARD_STATE"/*; }
BR='"prompt":"Carry on from /h/handovers/x.md"'
started() { run "$(post $ST "$BR")" >/dev/null; }
postr() { printf '{"session_id":"%s","hook_event_name":"PostToolUse","tool_name":"%s","tool_input":{%s},"tool_response":"%s"}' "$S" "$1" "$2" "$3"; }
moved() { run "$(post mcp__ccd_session_mgmt__detach_session '"session_id":"c1"')" >/dev/null; }

reset; exp "a start with Carry on passes" 0 "$(pre $ST "$BR")"
exp "offer card (title only) passes" 0 "$(pre $ST '"title":"Next task"')"
exp "o ROLE: builder refused" 2 "$(pre $ST '"prompt":"ROLE: builder\\nbuild it"')"
grep -q "helper working in the background" "$T/err" && ok || bad "o message"
exp "p REPORT BACK refused" 2 "$(pre $ST '"prompt":"do x. REPORT BACK when done"')"
reset; run "$(post $ST '"title":"offer"')" >/dev/null; [ ! -f "$CLAUDE_GUARD_STATE/handoff-$S" ] || ! grep -q child "$CLAUDE_GUARD_STATE/handoff-$S" && ok || bad "offer card recorded as child"
reset; started; exp "archive refused while child not ok" 2 "$(pre $AR '"session_id":"s1"')"
exp "archive of another chat passes" 0 "$(pre $AR '"session_id":"other"')"
moved; exp "archive ok after move-out" 0 "$(pre $AR '"session_id":"s1"')"
reset; exp "archive with no child passes" 0 "$(pre $AR '"session_id":"s1"')"
reset; started; run "$(stop 'Done.')" >/dev/null; blocked "stop with child not ok"
run "$(stop 'Done.')" >/dev/null; blocked "second send-back"
run "$(stop 'Done.')" >/dev/null; passed "third (max 2)"
reset; started; run "$(stop 'Holding: the user said wait')" >/dev/null; passed "Holding passes once"
run "$(stop 'Holding: the user said wait')" >/dev/null; blocked "Holding only one turn"
reset; started; moved; run "$(stop 'moved out and checked.')" >/dev/null; blocked "needs archive-or-stay line"
run "$(stop 'Archiving this chat now.')" >/dev/null; passed "Archiving line passes"
reset; run "$(post $ST '"prompt":"new task in my words"')" >/dev/null; moved; run "$(stop 'Staying: still building X')" >/dev/null; passed "Staying passes"
reset; run "$(post Write '"file_path":"/h/handovers/x.md"')" >/dev/null; started; moved
run "$(stop 'Staying: still working')" >/dev/null; blocked "Staying refused for own handover"
run "$(stop 'Archiving this chat')" >/dev/null; passed "then Archiving passes"
reset; run "$(post $AR '"session_id":"s1"')" >/dev/null; has=$(cat "$CLAUDE_GUARD_STATE/handoff-$S"); [ "$has" = archived ] && ok || bad "archive not recorded"
reset; started; exp "archive with self refused while child not ok" 2 "$(pre $AR '"session_id":"self"')"
moved; exp "archive with self ok after detach" 0 "$(pre $AR '"session_id":"self"')"
reset; run "$(post $AR '"session_id":"self"')" >/dev/null; [ "$(cat "$CLAUDE_GUARD_STATE/handoff-$S")" = archived ] && ok || bad "self archive recorded"
reset; started; run "$(post mcp__ccd_session_mgmt__list_sessions '')" >/dev/null; run "$(post mcp__ccd_sidebar__move_sessions '"session_ids":["c1"]')" >/dev/null; exp "list/move alone do not count" 2 "$(pre $AR '"session_id":"s1"')"
run "$(post mcp__ccd_session_mgmt__get_session '"session_id":"c1"')" >/dev/null; exp "get_session alone does not count" 2 "$(pre $AR '"session_id":"s1"')"
reset; started; run "$(postr mcp__ccd_session_mgmt__detach_session '"session_id":"c1"' 'Error: refused')" >/dev/null; exp "failed detach does not count" 2 "$(pre $AR '"session_id":"s1"')"
run "$(post mcp__ccd_session_mgmt__get_session '"session_id":"c1"')" >/dev/null; exp "get_session after refusal counts" 0 "$(pre $AR '"session_id":"s1"')"
reset; run "$(post mcp__ccd_session__hand_off_to_session '"title":"x","remaining_plan":"Carry on from `/h/handovers/y.md`"')" >/dev/null; grep -qx child "$CLAUDE_GUARD_STATE/handoff-$S" && grep -qx 'carry:/h/handovers/y.md' "$CLAUDE_GUARD_STATE/handoff-$S" && ok || bad "hand_off is a chat start / backtick path"
reset; exp "helper events ignored" 0 '{"session_id":"s1","agent_id":"a","hook_event_name":"Stop"}'
reset; started; run "$(stop 'Subtasks now running in their own chat. Done.')" >/dev/null; blocked "q 28/11 case"
reset; started; run "$(stop 'Subtasks are now running in their own chat.')" >/dev/null; blocked "q 28/11 reply"
grep -nEi 'savvy|Sunrise|Reuven|Projects/' "$H/handoff-guard.sh" "$H/tests/handoff-guard.test.sh" | grep -v 'grep -nEi' >/dev/null && bad "r Sunrise names found" || ok
echo "PASS $pass  FAIL $fail"; [ $fail = 0 ]
