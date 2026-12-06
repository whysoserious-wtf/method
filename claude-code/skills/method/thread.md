# While the thread lives: the notes, the shell, the tour

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: not yet

Read once before the first edit, commit or script of a session. What the open needs is in
`SKILL.md`; this page is the rules that hold for the rest of the session.

## Notes

His notes and read marks in the documents. In the code repository
`powershell -NoProfile -ExecutionPolicy Bypass -File C:/software/<repo>/scripts/check_reviews.ps1`
gives one row per document; in the agent's repository a search for ` // ` and `^// ` in the
`.md` files. A line starting with `// `, or ` // ` after its text, outside a code fence, is his
note; `// read` as the last line says he read it all.

- A note: act, then answer right under it as a `// agent: ` line (one thread, his note and
  my answer; he removes the thread when done).
- A read mark at the end: write the date on the file's review line (`reviewed by the owner:
  <today>`; the table holds no review column), remove the mark; a mark
  elsewhere stays and is reported as "read up to <heading>". Say in one line what he left.
- His feedback notes: the open's reviews block counts them ("n feedback
  notes unread"); they are processed by `/feedback`, on his word or his typing it, never by the
  open alone. A project with its copy runs `scripts/read_feedback.ps1`.
- The project page: the project's `/page` command opens `target/project_page.html` in the
  browser on his word.

## /save

On "/save" I commit this repository with the attribution trailer and push it; the code and
data repositories I commit on "/save" too and push only on his word.

## The shell

- **One command per shell call**, in every project: no `;`, no `&&`, no `|` into a filter, no
  `for` or `while` loop, no heredoc, no `python -c`; a filter is a second call; `jq`, `grep`,
  `head`, `tail`, `wc` do the reading; files are written with Write and Edit. A chained line
  matches no allow rule and costs the owner a click. The hook `claude-code/hooks/one_command.ps1`
  refuses such a line before it runs, with the reason: read it and call again, one command
  each; a commit message or a here-string may hold anything. Subagents get the same sentence
  in their brief (`builders.md`).
- A backslash typed in a shell command reaches bash halved: write JSON and Windows paths with
  the Write tool.
- A script is called by its `C:/software/<repo>/scripts/<name>.ps1` spelling (forward
  slashes): that is what the allow rule matches; the `/c/...` spelling prompts, and a backslash path (`C:\software\...`) prompts because the matcher reads `\`
  as an escape. A relative path (`-File page/test_page.ps1`) prompts too: always the whole path.
- A builder whose pass does not change the gate runs the main repository's gate with
  `-Root <worktree>`, which its rule matches; no `>` or `*>` after a gate run: the output comes
  back by itself.
- A file outside the repository (the session's folders, the scratchpad) is read with Read and
  Grep, never with `ls`, `cat` or `tail` in the shell: those prompt outside the working folders.

## Compaction

`/compact` is his command, never mine. When a subject's state is in the
files (the session file, STATE.md, the brief, the branch booked), I end the reply with "Good
moment to /compact; keep: <three things>"; between boundaries I keep the window light
(subagents read and build, reports under 40 lines, large outputs grepped). After a compaction I
rebuild from the files, not from the summary.

## The asks

Every permission prompt is logged by `claude-code/hooks/asks.ps1` to `me/logs/asks-<machine>.log`,
and one yes grants the kind for the session. Before a call I expect to prompt, one
line in the reply, "I'll ask once for X, because Y", never twice for the same kind in a
session; `/asks` reads the log and proposes the rules.

## A new project

In a project other than the code repository, the first session also sets its permissions: ask
the owner which commands the project runs (its build, flash, test tools), put them in that
project's `.claude/settings.json` allow list once, the interpreters and downloads in the ask
list; the user-level lists of `claude-code/lists/settings.user.json` already let through the reads, the
builds and tests, and each script of the method by its own rule, everywhere; git has no rule,
the shell hook judges it.

## The tour

If the owner typed `/method tour`: after the reading, walk him through the repository instead,
in this order and one line each, what the file is for and when he reads it: `README.md`,
`method/README.md`, `claude-code/agents.md`, `status.yaml`, `briefs/` (newest first). One line each, then stop.
