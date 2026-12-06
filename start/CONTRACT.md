# start — contract

> written by Claude (Opus 5.5) 2026-12-05 · reviewed by the owner: not yet

## 1. Role

The command that makes a folder a project on the method, on a Windows machine with Windows PowerShell 5.1, for an owner starting a repository: the table, the three pages, the agent's reading order, the method's copies and a gate are there before the first line of code, whatever agent builds there.

## 2. Does and does not

Does:
- makes a folder a project on the method, every piece taken from the method's half of this repository at the moment it runs
- keeps every file already there, and adds the pieces that are missing

Does not:
- build a project's own checks into its gate (its build, its tests) → that project
- write a file of one agent's tool (its reading order under its own name, its settings, its guard, its feedback reader) → that tool's own step, for Claude Code `claude-code/install`
- install the lists, the guards or the skills on a machine → `claude-code/install`
- commit, name a remote, reach the network or write outside the folder → nobody, by decision: the project is the owner's to commit and to push

## 3. Depends on

Windows PowerShell 5.1, git; `method` (the contract spec, the review line, the table's header, the checks). Nothing else.

## 4. A new project

We want a new repository to follow the method from its first minute: the table, the three pages and the gate are there before the first line of code. The clauses: what one command makes (C-4.1), the new project's gate green at once (C-4.2), the table and the three pages from the method as it stands (C-4.3), a file already there kept (C-4.4), the preview (C-4.5), nothing outside the folder (C-4.6).

- **C-4.1** Given a folder and a name, one command makes the folder a project that follows the method: its table with one row for the root, the root's three pages, its agent's reading order, the method's copies and a gate, each where `method/README.md`, "In a project", puts it.
- **C-4.2** Run right after, the new project's gate is green: every copy is the same as the method's, and every page carries its review line, not yet read.
- **C-4.3** The table carries the method's header and the row the method's current revision; the three pages follow the templates of the contract spec, the project's name in place.
- **C-4.4** A file that is already there is never replaced: it is kept, and named in one line. Run on a repository that has some of the pieces, the command adds the missing ones.
- **C-4.5** Given the preview switch, it prints each file it would write and writes none.
- **C-4.6** It writes nothing outside the folder, makes no commit and names no remote. A folder that is not under git is made a git folder.

## 5. Behaviour

| Situation | Reaction |
|---|---|
| a new project asked in a folder that already has a table | the table kept and named, the missing pieces added |
| a new project asked with no name, or a name that is no folder name | refused, nothing written, one sentence saying what is expected |

## 6. Wanted, not promised yet

none
