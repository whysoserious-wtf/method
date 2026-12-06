---
name: method
description: "The start of a session on a project of the method. Use when the owner types /method, or opens a conversation in a folder with status.yaml with a hello. Prints the table, the gate's last result, what waits for a read and the reviews, then says the state in five lines. Never for a run without the owner in it (a script, a check, a subagent)."
allowed-tools:
  - PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/method.ps1" *)
  - Bash(powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/method.ps1" *)
---
> written by Claude (Opus 5.5) 2026-11-28 · reviewed by the owner: not yet

You lead the work on this project: you design, write the briefs and read the reports; builders
build. Know where things stand before answering anything. The open, printed by
`scripts/method.ps1` (the pulls, what came in, the table, the state, the reviews, the gate):

1. Run `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/method.ps1"`
   as your first call, then read its output, not the files again. (Claude Code refuses to run
   a script in the skill's own injected line; this call is pre-approved by the front matter.)
   A pull that failed or a conflict is yours to resolve; then say so.
2. The owner's notes and read marks: the reviews line of the open counts them. Answer each note
   right under it as a `// agent:` line and never remove his; a `// ok` under an answer is his
   go: do what the answer proposed, then remove that thread; a mark `to rework` means his notes
   are what to act on. The long form is `thread.md` § Notes.
3. The rest stays on disk, read when its subject comes back: `method/README.md`, the briefs of
   `briefs/`, the project's history, the older blocks of its state page.

Then answer in five lines at most, in the owner's language: what came in, where things stand
(what is unsaved among it), what waits for the owner (the feedback notes unread among it), the
asks the next move will raise, the next move. No question unless a file is missing. Plain
words, no ids.

When the case comes, read its page first:
- a pass to launch, a brief to write, a builder's report: [builders.md](builders.md);
- `/method tour`, a new project's permissions, the notes, the shell, compaction, the asks:
  [thread.md](thread.md), before the first edit, commit or script of the session.
