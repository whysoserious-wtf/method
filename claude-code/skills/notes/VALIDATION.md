# skill notes — validation

> written by Lorisse 2026-11-10 · reviewed by the owner: not yet

This part is validated two ways:

- **By the gate**: the pages' own folder-free check, in the gate's method step. Promise by promise, it is in the table at the end.
- **By hand**: the steps below, in a session of Claude Code opened in the sample repository the project page makes for its own walk. It is the same at each run, and no step reads or changes this repository's pages.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in a few minutes.
2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File page/walk_sample.ps1`.
   - See: the path of the sample's page printed. The sample is the folder `target/walk-sample`.
3. Open a new Claude Code session in the folder `target/walk-sample`.
   - See: the session's prompt, in that folder.

## In a real session, on the sample

- [ ] **H-1** A note is answered under it, and an ok carries the thread out.
  It proves C-4.1 and C-4.2: your note and its answer read as one thread, and your ok is the only thing that removes it. It is one of the two steps that need a session.
  1. Open `target/walk-sample/gamma/README.md` as text, write `// is this clear?` on a line of its own under its paragraph, save, then type `/notes` in the session.
     - See: an answer right under yours, a line that starts with `// ` and the agent's name (on the sample, `// the agent: `), yours still there; one line in the reply naming the file and the heading.
  2. Open `target/walk-sample/beta/README.md` as text.
     - See: its review line, `ok`, then its first paragraph and, after it, `What it keeps: nothing outside the sample.`: your ok on the page carried out the thread it held.
  3. Under the answer in `target/walk-sample/gamma/README.md`, write `// ok`, save, then type `/notes`.
     - See: what the answer proposed done in the page, and its paragraph followed by what came after it before your note.
- [ ] **H-2** A read mark left by hand reaches the review line.
  It proves C-4.3: a read said by hand reaches the review line the same way the reader's button does. It is the other step that needs a session.
  1. Open `target/walk-sample/gamma/CONTRACT.md` as text, add `// read` as its last line, save, then type `/notes`.
     - See: its review line, `reviewed by the owner: ` and the day; its last line, `- **C-4.1** Gamma waits for your first read.`
  2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File page/walk_sample.ps1`.
     - See: the path of the sample's page: the sample is new again.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow what you do; this table follows the contract.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | — | H-1 |
| C-4.2 | — | H-1 |
| C-4.3 | — | H-2 |
| C-4.4 | 1 case · input, in the gate's method step (the pages name no drive-letter folder) | — |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
