# skill open — contract

> written by Claude (Opus 5.5) 2026-11-28 · reviewed by the owner: not yet

Human file; format: `method/contract_spec.md`. The part's stage is its row of `status.yaml`: in `design` its ids may still change; once the part has left `design` they are stable.

## 1. Role

The command `/open`: from any folder, Claude Code reads what a session on a project of the method needs at its start, in one call, on Windows.

## 2. Does and does not

- prints, in one go, the state a session needs: the pulls, the table, the state page, the reviews, the gate
- points the agent at the reference page of the case at hand

Does not:
- write a file: the pulls and the spend record's line of a finished day aside, it only reads → the agent that acts afterwards
- install itself at user level → `install`
- pick itself: it runs only when the owner types `/open` or opens a session with a hello

## 3. Depends on

Windows PowerShell 5.1, git, Claude Code's skills. The repository this skill's folder belongs to.

## 4. The open

We want the agent to know where the project stands before its first answer, from one call that never fails the command.

- **C-4.1** The open prints its blocks in this order, each under its `## ` heading: pull, came in, table, state, reviews, gate; a repository that keeps a spend record gets its block before the gate.
- **C-4.2** A repository that holds no memory gets no heading of one and no error: nothing of a memory, a journal or handed-over work is printed.
- **C-4.3** A pull that fails never aborts the call: it prints one line naming the repository and why, and the open goes on; a block that cannot be read says so in one line.
- **C-4.4** The open exits 0 always, a folder without a table included.
- **C-4.5** The table gives each row's name, its stage, its edits and the first clause of its `next` and its `last`; the state block is the first block of the project's state page.
- **C-4.6** The reviews block is one line of the review report and one line of the feedback notes of the folder; the gate block is the state, the day and the seconds of the folder's last gate run, or one line saying there is none.
- **C-4.7** The last line printed is the size, `open: <n> k bytes printed`.
- **C-4.8** A clone in any folder runs with no line edited: a script finds the repository it belongs to from its own folder, directly, through the install's junction or from the plugin's `skills/`, and a folder in neither layout finds none. The open prints that repository's real folder on one line, `the repository: <folder>`.
- **C-4.9** The open pulls the repository it belongs to and the repositories its owner lists to pull, no other; without the list, that repository alone.

## 5. Behaviour

| Situation | Reaction |
|---|---|
| `/open` typed outside the repository | the skill is found at user level (a junction to its folder) and runs the same script from there |
| a folder without `status.yaml` | the table block says so in one line, the rest is printed |
| no gate record in the folder | the gate block says so in one line |
| a repository that cannot be pulled | one line naming it and why; the open goes on |

## 6. Wanted, not promised yet

- none

## 7. Non-goals

No write but the pulls and the spend record, no network but the pulls, no decision: the open informs, the agent acts.
