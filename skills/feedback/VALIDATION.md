# skill feedback — validation

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

Human file; format: `method/contract_spec.md`.


This part is validated two ways:

- **By the gate**: the feedback reader's cases (`scripts/test_read_feedback.ps1`, the gate's feedback reader step), over a made-up folder given by `-Root`. Promise by promise, it is in the table at the end.
- **By hand**: the steps below. H-1 runs the reader in a terminal at the repository root, on a sample; H-2 and H-3 are the run in a real session, on a note you leave.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in about a quarter of an hour.

## The reader, on a sample

- [ ] **H-1** The reader lists the unread notes, one row each, and marks one read with its words and its picture kept.
  It proves C-4.1 and C-4.3: you see each note waiting, in order, and the mark never touches what you wrote.
  - Waits on: a sample holding a feedback folder: notes unread and read, sent and not, one with its picture and one without, one whose words run past a line.

## In a real session

- [ ] **H-2** A note you leave is answered in the log, marked read, and ends in the table.
  It proves C-4.1, C-4.2, C-4.3 and C-4.6: a note you leave reaches an answer you can find, in the log you already read. It is one of the two steps that need a session of Claude Code: it writes your note and its answer in this repository, as the skill is used.
  1. In the extension, press the feedback key on any page, write one sentence, save.
     - See: the note's `.md` and its picture under `feedback/`.
  2. In a Claude Code session in the same repository, type `/feedback`.
     - See: one row for your note: its stamp, unsent, its picture there, the screen, your first words.
  3. Open the day's file of the journal, this machine's section, at its end.
     - See: two lines: what your note says with its stamp and screen, then what is decided or done.
  4. Read the end of the reply.
     - See: one table: the stamp, the screen, your words short, the answer.
  5. Open the note's `.md` under `feedback/` as text.
     - See: its review line ends `reviewed by the agent: ` and the day; your words and the picture beside it as you left them.
- [ ] **H-3** The run is picked on your words.
  It proves C-4.6 and the Behaviour row of the plain words: they run the skill whole, not a partial reading. It is the other step that needs a session.
  1. Leave a second note as in H-2, then write "check the feedbacks" in plain words, no slash.
     - See: the run of H-2 for the new note alone: its row, its two lines in the log, the table.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow what you run; this table follows the contract.

The kinds: **output**, what the reader prints; **writes**, what it changes in a file; **refusal**, what it will not do.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | 16 checks · output (the rows, oldest first, the unread ones, the summary, a folder without notes) | H-1, H-2 |
| C-4.2 | — | H-2 |
| C-4.3 | 7 checks · writes (the field alone rewritten, his words, the encoding and line ends kept) | H-1, H-2 |
| C-4.4 | 6 checks · refusal (an unknown stamp, a bad stamp, a bad date: nothing written) | — |
| C-4.5 | 4 checks · writes (a read note of a closed month moved with its picture, the rest stays) | — |
| C-4.6 | — | H-2, H-3 |
| C-4.7 | 1 case · input, in the gate's open step (the pages name no drive-letter folder); the reader's cases run it on a made-up folder given by `-Root` | — |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
