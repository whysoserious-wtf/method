# Every agent, on one page

> written by Lorisse 2026-10-20 · reviewed by the owner: 2026-12-08, ok

The files named in the last column are the law; this page only points at them. Only the agents that touch this repository are here. An owner's other repositories keep their own list outside this page.

## Who runs, where, under what

| Agent | Runs as | Works in | May write | Must ask | Its rules live in |
|---|---|---|---|---|---|
| **The agent** | Claude Code, `/method` from any folder | the owner's repositories | the documents, the table, the skills, the briefs | a delete, a download, a push of another repository, a new agent row | `claude-code/skills/method/SKILL.md`; `method/README.md` |
| a build pass | a subagent the agent launches on the owner's word, one per pass (today a Claude model one tier under the agent's: the layer is the role, not the model, and another maker's model fits the row the day it is tried) | a worktree on `agent/<name>`, one part | that part and its row, one commit when green; never main, never a push | a download, a part beyond its own, an interpreter run | the pass brief (`briefs/<part>.md`); `status.yaml`, column `edits` |
| the night runner (not yet) | `night.ps1` on Task Scheduler, `claude -p` | a worktree per `auto` row | an `agent/<task>` branch, a report | nothing: a blocked edit ends the task | `status.yaml`, column `edits` (`auto`) |

Nothing runs on its own today: no scheduler, no background task, no network call but git and the model. A download, a push of another repository, a force push, the delete of a folder and the sending of a mail each wait for the owner's word, said in plain text: no skill stands for it.

## What stops a prompt, and what forces one

The layers, each with its contract: the user-level lists and their lint (`claude-code/lists/`), the table's `edits` column enforced by the edit guard, one command per shell call, and the owner's data folders read only on his yes (the hooks in `claude-code/hooks/`). What each allows, asks or refuses is written in `claude-code/lists/CONTRACT.md` and `claude-code/hooks/CONTRACT.md`; this page only says the layers exist. Every thread and every subagent runs under the same user-level lists; a pass in a worktree is also under that project's own `.claude/settings.json`.

## To see it live

- `/method` says who is running and what waits for the owner.
- The project page (`page/project_view.ps1 -Html -Open`): the gate, the parts, what needs him.
