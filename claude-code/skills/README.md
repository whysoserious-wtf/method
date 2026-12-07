# The skills, a walkthrough

> written by the agent 2026-11-05 · reviewed by the owner: not yet

A skill is what you type as `/<name>` in Claude Code: a page the agent then follows. Nothing runs by itself: a skill runs when you type it, in the folder you are in. Two of them, `/feedback` and `/asks`, the agent also picks on your plain words.

There are five. Each is a folder of `claude-code/skills/` with its `SKILL.md` (what the agent follows) and its three documents (README, CONTRACT, VALIDATION). `claude-code/install/sync-claude.ps1` installs them user-level as junctions to these folders, so they work from any folder. A skill's page calls only the scripts of its own `scripts/` folder, and they find the repository from where they are: a clone in any folder works with no line edited.

## The five skills

| You type | When | What it does | What it writes | May ask you |
|---|---|---|---|---|
| `/method` | first word of every session | pulls your repositories, reads the table, the reviews and the gate, then says in five lines what came in, where things stand, what waits for you, the asks, the next move | a review date where you left `// read` | nothing; one question if a file is missing |
| `/method tour` | when you come back after a while, or on a new machine | walks you through the repository, one line per file: what it is for, when you read it | nothing | nothing |
| `/feedback` (or "check the feedbacks") | after an app of yours left feedback notes in its `feedback/` folder | reads each unread note, answers it in two lines in the folder's log, books it as a decision or a pass item when it is one, marks it read | the answers; the decisions and pass items; the date on each note | nothing, unless a note is a question only you can answer |
| `/notes` | after you annotated pages (`// ` lines, `// ok`, `// read`) | answers each note right under it, makes the edit a note asks for, closes a thread you okayed, dates the page you read | the pages you annotated | nothing |
| `/asks` (or "the asks") | when the permission prompts annoy you | reads the asks log, groups the prompts by kind, says why each prompted, proposes one rule per kind, in the shape that fires, with one line naming another call it would let through | nothing until you say apply; then the lists and the install | your word on each rule |
| `/disk` | when the disk fills | shows what the builds weigh, one row per folder | nothing | `/disk prune` removes the safe folders, `/disk hard` every build folder: the remover is a script of its own, asked at every run |

Each skill's own README says the rest: what it never does, and how to check it.

## Words, not skills

- **"save"**: the agent commits this repository and pushes it. Another repository is committed too, and pushed only on your word.
- **"push"**: a separate word, always yours.

## What is never a skill

A download, a push of another repository, a force push, a delete of a folder, a send of a mail: each is your word, said in plain text, never a slash.

A skill never calls a model by itself: it is read by the agent you are already talking to.

`/asks` never proposes to allow a download, an interpreter, a force push, a delete or a key. `/feedback` never deletes a note, never edits your words, never sends.

## Your own commands

A file you put in `commands/` is yours: a prompt you type as `/<its name>`, in the folder that holds it. This repository ships none.

## Where the rules are

- Who runs and what each may write: `claude-code/agents.md`.
- What stops a prompt and what forces one: `claude-code/agents.md`, then `claude-code/lists/README.md` and `claude-code/hooks/CONTRACT.md`.
