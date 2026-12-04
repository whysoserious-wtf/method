# method — validation

> written by the agent 2026-11-04 · reviewed by the owner: not yet

Human file; format: `contract_spec.md`.


This part is validated two ways:

- **By the gate**: the cases of the review report (`checks/test_reviews.ps1`), of the history and the page checks (`gate/`), and the gate itself. Promise by promise, it is in the table at the end.
- **By hand**: the steps below, in a terminal, on the sample repository the project page makes for its own walk. It is the same at each run, and no step reads or changes this repository's pages.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in about a quarter of an hour.
2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File page/walk_sample.ps1`.
   - See: the path of the sample's page printed. The sample is the folder `target/walk-sample`.

## The gate

- [ ] **H-1** The gate keeps the record of its run, step by step.
  It proves C-8.1 and C-8.2: one command says the repository is green, and the project page shows that run as it was, not as remembered.
  1. In the terminal, run `Get-Content target/gate.json`.
     - See: `"state": "green"`, the day and hour of the run you just made, each step with its state and its seconds, the step `history` among them, and a last line `tests` with the count of each.

## The review report

- [ ] **H-2** The review report gives each document one row: its state, then your mark.
  It proves C-4.1, C-5.1, C-5.2 and C-5.3: you see at a glance which documents wait for you, and a part's review state is your marks and nothing else.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/checks/check_reviews.ps1 -Root target/walk-sample`.
     - See: one row a document. The three of `alpha` say `reviewed`, a day, `ok`; `beta/CONTRACT.md` says `changed since`, with under it `clauses: C-4.2 reworded`; `beta/README.md` says `answered`; the three of `gamma` say `never reviewed` and a dash.
  2. Read the last line.
     - See: `reviews: 19 file(s): 12 reviewed, 2 changed since, 5 never reviewed, 0 no line, 0 unknown mark`.
  3. Open `target/walk-sample/alpha/README.md` as text and read the line under its title.
     - See: written by the agent and a day, reviewed by the owner and a day, `ok`: the day and the mark its row gave.
- [ ] **H-6** What waits for your read is judged on the page's text, by the report alone.
  It proves C-4.4, C-5.4 and C-5.5: a page comes back to you when its words changed or when it answers you, never because a date or a commit moved.
  1. At the end of `target/walk-sample/alpha/README.md` add two lines, `// why this line?` then `// agent: an answer`, the colon right after the name with no space before it (that is how the report tells an answer of the agent's from a note of yours); save, then run `powershell -NoProfile -ExecutionPolicy Bypass -File method/checks/check_reviews.ps1 -Root target/walk-sample`.
     - See: the row of `alpha/README.md` says `answered`.
  2. Add a third line, `// ok`, under the answer; save, then run `powershell -NoProfile -ExecutionPolicy Bypass -File method/checks/check_reviews.ps1 -Root target/walk-sample`.
     - See: its row says `reviewed` again.
  3. Take the three lines out, change one word of a sentence; save, then run `powershell -NoProfile -ExecutionPolicy Bypass -File method/checks/check_reviews.ps1 -Root target/walk-sample`.
     - See: its row says `changed since`.
  4. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File page/walk_sample.ps1`.
     - See: the path of the sample's page: the sample is new again.
  5. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/checks/check_reviews.ps1 -Root target/walk-sample`.
     - See: the row of `alpha/README.md` says `reviewed` and `ok`.

## A project's own checks

- [ ] **H-3** A project knows when its copy of a method piece is not the canonical one, and which revision it compared with.
  It proves C-6.1 to C-6.5: a rule ported in one project and forgotten in another shows as a row that says so, and a machine without this repository never turns a project's gate red.
  - Waits on: the sample holding the method's copies as a project does; until then this step needs another project, which a walk must not.
- [ ] **H-4** A long comment in the code is named, file and line.
  It proves C-7.1 and C-7.2: comments stay short enough to be read, and a long one stops the project's gate with the place to fix.
  - Waits on: the sample holding a code file under a row of its table.

## The feedback reader

- [ ] **H-5** Your feedback notes are listed, marked read with their words and picture kept, and a closed month's read notes move to the archive.
  It proves C-9.1 to C-9.4: every note of yours gets an answer on record before it is marked read, and nothing you wrote or captured is edited or deleted by the reading.
  - Waits on: the sample holding a feedback folder with notes of two months.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow what you run; this table follows the contract, promise by promise.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | the review report (a file without it is `no line`) | H-2 |
| C-4.2 | — | — |
| C-4.3 | — | — |
| C-4.4 | — | H-6 (a note of yours and its answer in a document) |
| C-4.5 | the gate's history step (step 8): the check over every exported page, and its cases · input (a pass number, a revision, a date, a quotation, a review line holding an update, a pass or a third date) and left alone (a review line with its two dates and the mark, a run log row, a code block) | H-1 |
| C-4.6 | the gate's history step: 1 case · output (two threads counted, the step green) | H-1 (the count in the history line) |
| C-5.1 | 3 checks · input (which pages are listed), and the gate's review step | H-2 |
| C-5.2 | 7 checks · output (each state, each mark, a word that is no mark) | H-2 |
| C-5.3 | 2 checks · output (the summary's counts, never a red) | H-2 |
| C-5.4 | 13 checks · fixtures (the text changed, a mark committed the next morning, the review line reworded, blank lines only, the hour from the record and without one) | H-6 |
| C-5.5 | 6 checks · fixtures (a note added, a note answered, his ok under the answer) | H-6 |
| C-5.6 | 9 checks · fixtures (a clause added, removed, reworded; the wording only) | H-2 |
| C-5.7 | 8 checks · output (the data's form, nothing written, nothing of the repository read run) | — |
| C-6.1 | each project's gate | H-3 |
| C-6.2 | each project's gate | H-3 |
| C-6.3 | — | H-3 |
| C-6.4 | — | H-3 |
| C-6.5 | — | H-3 |
| C-7.1 | each project's gate | H-4 |
| C-7.2 | each project's gate | H-4 |
| C-8.1 | — | H-1 |
| C-8.2 | — | H-1 |
| C-8.3 | the gate's step 7 | — |
| C-8.4 | the gate's step 16: 7 cases · input (an operator 5.1 lacks, an accent in UTF-8 without its mark, a script opening on code, one opening on # lines) and left alone (a clean script, the accent with its mark, `&&` inside a string); then the check over every script of the repository | — |
| C-9.1 | the gate's step 3 (the reader's cases: the rows, the unread, the counts) | H-5 |
| C-9.2 | the gate's step 3 | H-5 |
| C-9.3 | — | H-5 |
| C-9.4 | the gate's step 3 (the reader's cases: a read note of a closed month moved with its picture, an unread one and the current month kept, the root only listed) | H-5 |
| C-10.1 | the gate's step 12: 5 cases · input (a count of cases in a quoted line, of steps in words) and left alone (a coverage kind's count, a count named right after it, a run log row and a code block); then the check over every exported page | — |
| C-10.2 | the gate's step 13: 4 cases · input (a path there, a path missing, one read from the page's folder) and left alone (a placeholder, a pattern, `target/`, a machine's folder, a `kit: use` line); then the check over every exported page | — |
| C-10.3 | the gate's step 14: 4 cases · input (a contract and its validation agreeing; a clause with no row, a row with no clause, a clause with two rows); then the check over every exported pair | — |
| C-10.4 | the gate's step 14: 3 cases · input (a step cited not there, a ticked step, a step of another page); then the check over every exported pair | — |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
