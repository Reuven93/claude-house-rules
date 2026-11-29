# Your Claude Code rules

This is a small kit that sets up Claude Code on your Windows PC the way it works best for building apps and claude.ai artifacts: it does the work itself, plans only for unclear or large jobs, uses helpers working in parallel only when a job splits into separate parts, keeps handover notes so a new chat can carry on, and talks to you in short, plain sentences. It is a set of rules, two skills, one helper type, one automatic check and a few settings.

## One-time setup
1. Open Claude Code in any folder and paste this message (no GitHub account or sign-in needed):

```text
My husband set up rules for how you should work for me. Clone https://github.com/Reuven93/claude-house-rules into a folder called claude-house-rules in my home folder, follow its INSTALL.md, and set everything up for me. Ask me only for the yes/no permissions.
```

2. Claude shows you a short list of what it will change and asks permission several times to copy files into `.claude`. Say Yes. It backs up anything it replaces (in `.claude\shared-rules-backup\`).
3. Start a new chat. The rules are now active.

## Updating later
Open Claude Code and say:

```text
update my rules
```

(Saying "update my house rules" also works.) Claude pulls the newest version, shows you what changes, waits for your OK, then installs it. Start a new chat afterwards.

## Your own rules
Add your own rules to `~/.claude/CLAUDE.md` (in `C:\Users\<your name>\.claude\`) under the heading "My own rules". Updates never touch that section; they only replace the kit's `shared-rules.md`.

## What it changes in your settings
It sets the model to Opus at medium effort, makes helpers run on Sonnet, and adds one automatic check that sends a reply back once if it is too long or uses jargon. Everything else in your settings stays as it is.

## How the work runs
The chat you talk to runs on **Opus** and does the work itself. For a clear job it builds at once; for an unclear, risky or large job it shows a short plan and waits for your OK. Say "quick" for a fast answer with no plan. When a job has separate parts that touch different files, it starts background builders (`helper-builder`, Sonnet) to do them at the same time. In the desktop app pick Opus in the model picker (in the terminal: `/model opus`).

## "Follow the rules"
If Claude drifts (long answers, redoing work, changing things you did not ask for), say **"follow the rules"**. It re-reads your rules, checks what it has done so far, tells you in 1-3 lines what slipped, fixes it and carries on.

## Opening Claude Code in a project folder
- Desktop app: pick the project's folder when you start a chat.
- Terminal: `cd` into the folder, then run `claude`.

Start each project's chat in that project's folder so its own notes are found.

## Tips
- Say "full run" when you want the complete test suite instead of just what changed.

## Troubleshooting
If Claude Code says it can't find Git Bash, paste this into PowerShell, then restart Claude Code:

```text
setx CLAUDE_CODE_GIT_BASH_PATH "C:\Program Files\Git\bin\bash.exe"
```
