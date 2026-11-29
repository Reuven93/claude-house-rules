---
name: rules-check
description: "Use when I say \"follow the rules\", \"are you following the rules\", \"are you applying the shared rules\", \"are you applying the house rules\" or \"rules check\": audits this chat against my rules and fixes any slips."
---

# Rules check

Never keep a copy of the rules in this skill; always read the live ones.

1. Read the live rules: `~/.claude/shared-rules.md` and `~/.claude/CLAUDE.md` (on Windows `C:\Users\<name>\.claude\`; the second holds "My own rules", which win over the shared rules), plus the current project's `CLAUDE.md` if there is one.
2. Audit what this chat has done so far. Mark each pass, slip or not-applicable:
   - Main chat on Opus, medium effort, doing the work itself; Fable never used.
   - Plan and OK only when the job was unclear, risky or large; clear jobs built at once.
   - Builders only for separate parts that touch different files; follow-ups on the same files went to the same builder.
   - Handover read first; no work redone that it marks as done.
   - Only the wrong part read, changed and tested.
   - Money changes: one known figure checked before saying done.
   - Handover current and saved at each break.
   - Replies short, plain, answer first; commands paste-ready with the window named.
3. Reply in 1-3 lines: the version line from the top of `shared-rules.md` and the version line (if any) in "My own rules" (e.g. "Shared rules version 29/11/2026"), what slipped (if anything) and the fix being applied now. Name any "My own rules" entry or project rule that overrides a shared rule. Then apply the fixes and carry on. Do not start unrelated tidying.
