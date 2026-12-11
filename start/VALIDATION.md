# start — validation

> written by Lorisse 2026-12-05 · reviewed by the owner: not yet

| Last run | Where it stands | Waiting on |
|---|---|---|
| none yet | H-1 to walk | the owner's walk |

This part is validated two ways:

- **By the gate**: the new project's cases (`start/test_new_project.ps1`), each on a folder made for it under `target/`, the new project's own gate run there; the gate runs them in slices, each its own folder, their counts summed. Promise by promise, it is in the table at the end.
- **By hand**: the step below, in a terminal at the repository root, on a folder under `target/start-walk/`, cleared before each walk.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in a few minutes.
2. In the terminal, run `Remove-Item -Recurse -Force -ErrorAction SilentlyContinue target/start-walk`.
   - See: the prompt again: the walk's folder is cleared.

## A new project

- [ ] **H-1** A new project follows the method from its first minute.
  It proves C-4.1 and C-4.2: without it, a new repository lives outside the method until someone notices.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File start/new-project.ps1 -Path target/start-walk/new-project -Name sample`.
     - See: one `wrote ->` line a file, `AGENTS.md` and `docs/review_line.md` among them, and its last line, `project ready ->` with the folder.
  2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File target/start-walk/new-project/scripts/verify.ps1`.
     - See: its last line, `green`.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is the owner's to read.

| Clause | What is checked | Automated | By hand |
|---|---|---|---|
| C-4.1 | one command makes the project | 12 cases · writes (an empty folder: the table, the three pages, the agent's reading order, the copies, the gate, each in its place, no file of one agent's tool; six refusals: no name, a name that is no folder name, no folder) | H-1 |
| C-4.2 | its gate green at once | 8 cases · output (the new project's own gate run right after: green; its copies check says every copy the same; a copy that differs and a machine without the method's folder each a note, the gate still green; a part cut in pages: green as written, still green with a subject opening on `1. Role`, a frame citing its subjects' steps and a subject citing the frame's and another's, then red on each fault of its pages, a section `4` and a step in the hundred of no subject among them, each named) | H-1 |
| C-4.3 | the table and the pages from the method as it stands | 4 cases · output (the table's header the method's, the row's revision the method's current one; the three pages hold the name and the templates' sections; the templates and the revision read when the command runs) | — |
| C-4.4 | a file already there kept | 4 cases · writes (a second run changes no byte and names each file kept; a folder with a table of its own: the table kept to the byte, the missing pieces added) | — |
| C-4.5 | the preview | 3 cases · output (the preview names each file and writes none) | — |
| C-4.6 | nothing outside the folder | 3 cases · writes (nothing outside the folder; no commit, no remote; a folder not under git made a git folder) | — |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
