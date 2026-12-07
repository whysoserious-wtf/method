# skill asks — validation

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

This part is validated two ways:

- **By the gate**: the pages' own folder-free check, in the gate's method step; the log's lines themselves are the hooks' cases (`claude-code/hooks/VALIDATION.md`). Promise by promise, it is in the table at the end.
- **By hand**: the steps below, in a session of Claude Code: nothing runs but the agent reading the logs.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in about a quarter of an hour.

## In a real session

- [ ] **H-1** The prompts read as one table by kind, and one proposal a kind.
  It proves C-4.1 to C-4.5 and C-4.7: every prompt is seen as a kind, a grant counted apart from a yes, the dangerous ones never offered, each rule offered in the shape that fires with a call it would also let through, and nothing moves without you. It is one of the two steps that need a session.
  - Waits on: an asks log made for the walk, read in place of the machines' own: a kind asked in two sessions, a kind let through on a yes and on an up-front grant, a chain, a download, a force push, and the same lines at each run.
- [ ] **H-2** The run is picked on your words.
  It proves C-4.5 and the Behaviour row of the plain words: they run the skill whole, and still change nothing. It is the other step that needs a session.
  1. In a Claude Code session in this repository, write "the asks" in plain words, no slash.
     - See: one table, a row a kind with its counts, its first and last time and an example; under it the reason and one proposed line a kind.
  2. Read the end of the reply.
     - See: the question of which lines to apply, left to you.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow what you do; this table follows the contract.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | — | H-1 |
| C-4.2 | — | H-1 |
| C-4.3 | — | H-1 |
| C-4.4 | — | H-1 |
| C-4.5 | — | H-1, H-2 |
| C-4.6 | 1 case · input, in the gate's method step (the pages name no drive-letter folder) | — |
| C-4.7 | — (the proposals are the agent's words; the lint then holds every rule applied to the shape that fires, `claude-code/lists/CONTRACT.md` C-4.7 and C-4.15) | H-1 |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
