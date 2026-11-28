#!/bin/bash
# UserPromptSubmit: adds one standing sentence to every new turn (additionalContext). Plain bash, no jq.
cat >/dev/null
printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"Do it as fast as possible, do not over-test, do not duplicate work. Split work up if it will make it faster, and if there is something you can do in the meantime, do it. Run stuff on this computer if you can as it can run more helpers and builders."}}'
exit 0
