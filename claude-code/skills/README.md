# The skills — what the owner types as /<name>, a walkthrough

> written by Lorisse 2026-11-05 · reviewed by the owner: not yet

A skill is what the owner types as `/<name>` in Claude Code: a page the agent then follows, in the folder the owner is in. This folder holds the five, each in a folder of its own with its page and its three documents. Nothing here runs by itself; the install makes each skill user-level, so it works from any folder, and a clone in any folder works with no line edited.

## The words

- **a skill**: a folder with its `SKILL.md`, the page the agent follows, and its README, CONTRACT and VALIDATION.
- **picked**: started by the agent itself on the owner's plain words: `/method` on a hello, `/feedback` on "check the feedbacks", `/asks` on "the asks"; `/notes` and `/disk` run only when typed.
- **a pre-approved call**: the one script a skill's header lets run with no prompt, from its own `scripts/` folder.
- **the junction**: the link the install makes from the user skills folder to a skill's folder here.
- **/save**: a word, not a skill: the agent commits this repository and pushes it; another repository is committed too, and pushed only on the owner's word.

## What is in it

- `method/`: `/method`, the start of a session: the pulls, the table, the reviews and the gate, then five lines; `/method tour` walks the repository one line a file.
- `feedback/`: `/feedback`: each unread feedback note answered in the folder's log and marked read.
- `notes/`: `/notes`: the owner's notes in the pages answered under them, an okayed thread carried out, a page marked read by hand dated.
- `asks/`: `/asks`: the permission prompts read by kind, one rule proposed a kind, applied only on the owner's word.
- `disk/`: `/disk`: what the builds weigh and the leftover branches and worktrees; "prune" removes the safe ones, "hard" every build folder, each run asked.

## Where to start

1. Install them once a machine: `claude-code/install/sync-claude.ps1` makes one junction a skill.
2. In a project of the method, type `/method`.
3. Read a skill's own `README.md` for its map, then its `CONTRACT.md` for what it never does.
4. Who runs and what each may write: `claude-code/agents.md`. What stops a prompt and what forces one: `claude-code/lists/README.md`, then `claude-code/hooks/CONTRACT.md`.
