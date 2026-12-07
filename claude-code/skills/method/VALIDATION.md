# skill method — validation

> written by Claude (Opus 5.5) 2026-11-28 · reviewed by the owner: not yet

| Last run | Where it stands | Waiting on |
|---|---|---|
| never | no step walked yet | your walk of H-1 to H-3 |

This part is validated two ways:

- **By the gate**: the open's cases (`scripts/test_method.ps1`, the gate's method step), over made-up folders; they also hold the cases of no fixed folder for every skill. Promise by promise, it is in the table at the end.
- **By hand**: the steps below. H-1 runs in a terminal at the repository root, on the sample repository the project page makes for its own walk, the same at each run; H-2 and H-3 are the open in a real session.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`.
2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File page/walk_sample.ps1`.
   - See: the path of the sample's page printed. The sample is the folder `target/walk-sample`.

## The open, on the sample

- [ ] **H-1** The open prints its blocks in order, and a pull that fails or a block it cannot read is one line.
  It proves C-4.1 to C-4.6: the agent gets the whole state from one call, and nothing missing ever stops it.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/skills/method/scripts/method.ps1 -Root target/walk-sample -AgentRepo target/walk-sample`.
     - See: a title naming the sample's folder, then `the repository: ` and the folder of this clone.
  2. Read the block `## pull`.
     - See: `walk-sample: pull failed (There is no tracking information for the current branch.), 0 unsaved`, then the block `## came in`, `nothing`.
  3. Read the block `## table`.
     - See: one line a row of the sample's table, the first `alpha · test · open · next: nothing waits · last: both steps walked green`.
  4. Read the block right after the table.
     - See: `## state`, then `no docs/STATE.md here`.
  5. Read the blocks `## reviews` and `## gate`, then the last line.
     - See: `feedback: 0 notes, 0 unread, 0 sent`; the sample's gate record, `green`, its day and its seconds; the last line, `method:` and the size in k bytes printed.

## In a real session

- [ ] **H-2** `/method` starts a session in this repository.
  It proves C-4.1 and C-4.6 in a real session. It is one of the two steps that need a session of Claude Code: it reads your real state and changes nothing of it but the pulls.
  1. Open a new Claude Code session in this repository's folder and type `/method`.
     - See: its first call runs `method.ps1` and its output follows, the call pre-approved.
  2. Read the answer.
     - See: five lines at most: what came in, where things stand, what waits for you, the asks, the next move.
- [ ] **H-3** `/method` from a folder that is no repository.
  It proves C-4.3: the skill is found from any folder, and the open never depends on the folder having anything. It is the other step that needs a session.
  1. Open a new Claude Code session in your home folder and type `/method`.
     - See: its first call names `method.ps1` in the folder `method` of your user-level skills folder.
  2. Read the block `## table` of its output, then the answer.
     - See: `no status.yaml here`, then the five lines.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the assistant; nothing here is yours to read. The steps above follow what you run; this table follows the contract.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | 3 cases · output (the blocks found by their headings and in their order, no pull block when the pulls are off, nothing of an agent's own folder printed) | H-1, H-2 |
| C-4.2 | 1 case · input (a folder without a table: one line) | H-1 |
| C-4.3 | 2 cases · exit code (a full folder, a bare one) | H-1, H-3 |
| C-4.4 | 4 cases · output (the table's lines, its first clauses, its stages and edits; the state's first block) | H-1 |
| C-4.5 | 1 case · output (no gate record: one line) | H-1 |
| C-4.6 | 2 cases · output (the size last, with and without a table) | H-1, H-2 |
| C-4.7 | 17 cases · input and output (a skill finds its repository from each of the three ways it is installed, and from nowhere else; the open run from each prints its own repository's folder; no skill's page names a drive-letter folder) | — |
| C-4.8 | 2 cases · input and output (which folders the open pulls) | — |
| C-4.9 | 3 cases · input and output (a folder holding a review report, a feedback reader and a spend record of its own where a project, the method and a skill keep them, each leaving a file behind if run: none ran, no file left; the reviews block from the method's report and the feedback skill's reader; no spend block for a folder that is not the skill's repository) | — |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
