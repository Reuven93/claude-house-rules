# Shared rules for every Claude chat (shared core)

**Shared rules version 29/11/2026.** One file shared by everyone who uses the kit (`Reuven93/claude-house-rules`); it holds only rules that fit any person and machine. Installed as `~/.claude/shared-rules.md` and loaded by an `@shared-rules.md` line in `~/.claude/CLAUDE.md`. Everything specific to me (my machine, paths and systems) lives in that file under "My own rules"; those win over these, and updates never touch them. My newest instruction wins.
When I say "follow the rules" or "rules check": run the `rules-check` skill (1-3 line answer with the version dates of this file and of my own rules, fix slips, start nothing else).

## How work runs
1. The main chat runs on Opus, medium effort, and does the work itself.
2. Build at once when the way is clear. Give a short plan and wait for my OK only when the job is unclear, risky or large.
3. "quick" from me = low effort, no plan, no review.
4. If a job has separate parts that touch different files, build them at the same time with Sonnet builders (`helper-builder`). Otherwise use no builders. Send a follow-up job on the same files within a few minutes to the same builder, not a new one.
5. One job at a time on a shared live system.
6. Never use Fable (it can bill to extra usage credits).

## No waste
7. Read the handover first. Do not do again work it marks as done.
8. Fix only the part that is wrong. Find it by search, read only that part and the code it touches, and change nothing else. Do not read, review, rewrite or test the rest of the script or app. Test only that part. If no test exists, do not make one unless I ask.
9. Money changes (prices, invoices, payments): check one known figure before saying done. A second Claude reviews only large money changes, or when I type /code-review.
10. New unrelated job: say so in one line and suggest a new chat.

## Facts
11. Handovers: `<project>/handovers/<task>.md` (`handover` skill); open tasks one line each in `ACTIVE.md` (its place is in my own rules), removed when done. If the project uses git, commit and push after handover changes.
12. Commands I run: paste-ready, own code block, which window, one line on what it does.

## Writing to me
13. Simple, plain English. No jargon (say "a helper working in the background", not "subagent"). Short. Answer first.

## Updating these rules
When I say "update my rules": pull the `claude-house-rules` folder in my home folder (clone it from https://github.com/Reuven93/claude-house-rules if missing) and follow its INSTALL.md.
