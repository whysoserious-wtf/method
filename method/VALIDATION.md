# method — validation

> written by Lorisse 2026-11-04 · reviewed by the owner: not yet

This part is validated two ways:

- **By the gate**: the cases of the review report (`checks/test_reviews.ps1`), of the history and the page checks (`gate/`), and the gate's own cases (`gate/test_gate.ps1`, made-up lists of tiny steps run by the gate). Promise by promise, it is in the table at the end.
- **By hand**: the steps below, in a terminal, on the sample repository the project page makes for its own walk. It is the same at each run, and no step reads or changes this repository's pages.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in a few minutes.
2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File page/walk_sample.ps1`.
   - See: the path of the sample's page printed. The sample is the folder `target/walk-sample`.

## The gate

- [ ] **H-1** The gate keeps the record of its run, step by step, the method's checks first.
  It proves C-5.1, C-5.2 and C-5.5: one command says the repository is green, the project page shows that run as it was, not as remembered, and a tool's checks come after the method's.
  1. In the terminal, run `Get-Content target/gate.json`.
     - See: `"state": "green"`, the day and hour of the run you just made, `"whole": true`, each step with its state and its seconds, the method's first, `history` and `halves` among them, then the tool's half's, `hooks` the first of them, and a last line `tests` with the count of each.

## The review report

- [ ] **H-2** The review report gives each document one row: its state, then your mark.
  It proves C-8.1, C-9.1, C-9.2 and C-9.3: you see at a glance which documents wait for you, and a part's review state is your marks and nothing else.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/checks/check_reviews.ps1 -Root target/walk-sample`.
     - See: one row a document. The three of `alpha` say `reviewed`, a day, `ok`; `beta/CONTRACT.md` says `changed since`, with under it `clauses: C-4.2 reworded`; `beta/README.md` says `answered`; the three of `gamma` say `never reviewed` and a dash.
  2. Read the last line.
     - See: `reviews: 19 file(s): 12 reviewed, 2 changed since, 5 never reviewed, 0 no line, 0 unknown mark`.
  3. Open `target/walk-sample/alpha/README.md` as text and read the line under its title.
     - See: written by the agent and a day, reviewed by the owner and a day, `ok`: the day and the mark its row gave.
- [ ] **H-5** What waits for your read is judged on the page's text, by the report alone.
  It proves C-8.4, C-9.4 and C-9.5: a page comes back to you when its words changed or when it answers you, never because a date or a commit moved.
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
  It proves C-4.1 to C-4.5: a rule ported in one project and forgotten in another shows as a row that says so, and a machine without this repository never turns a project's gate red.
  - Waits on: the sample holding the method's copies as a project does; until then this step needs another project, which a walk must not.
- [ ] **H-4** A long comment in the code is named, file and line.
  It proves C-7.1 and C-7.2: comments stay short enough to be read, and a long one stops the project's gate with the place to fix.
  - Waits on: the sample holding a code file under a row of its table.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow what you run; this table follows the contract, promise by promise.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | each project's gate | H-3 |
| C-4.2 | each project's gate; the new project's cases: 1 case · output (a copy that differs, a note on the gate's line, the gate green) | H-3 |
| C-4.3 | the new project's cases: 1 case · output (no method's folder on the machine, a note on the gate's line, the gate green) | H-3 |
| C-4.4 | — | H-3 |
| C-4.5 | — | H-3 |
| C-5.1 | the gate's own cases: 5 cases · output (every step of a green list run, the last line `ALL GREEN`; two red steps and one that prints no green line among greens, every step run to its end, each red named with its exit code or why and its seconds, the last line `RED`; slices of a script running a group twice, the last slice red) | H-1 |
| C-5.2 | the gate's own cases: 5 cases · output (the record green or red, `whole`, each step's state and why in the list's order; the counts of the green steps as printed, a sliced script's slices summed to its whole count) | H-1 |
| C-5.3 | the gate's own cases: 7 cases · input (a clean branch, the step naming nothing run alone; a file one step reads, committed; a file read left unstaged; a file no step names, untracked; a gate script, staged; main with no `origin/main`) and output (the skipped steps in the record, `whole` false, the last line not whole with how many ran of how many) | — |
| C-5.4 | the gate's scripts step: 7 cases · input (an operator 5.1 lacks, an accent in UTF-8 without its mark, a script opening on code, one opening on # lines) and left alone (a clean script, the accent with its mark, `&&` inside a string); then the check over every script of the repository | — |
| C-5.5 | — | H-1 |
| C-5.6 | the gate's halves step: 10 cases · input (a script of the method's half that loads, runs or copies a file of a tool's half, a page that runs one, one of the two places allowed copied into another file) and left alone (a page pointing at the tool's half in words, a comment, a made-up file written there, the tool's half loading the method's, the gate's list of a tool's checks, the page's token counter); then the check over the method's half | — |
| C-5.7 | the gate's halves step: 15 cases · input (a page, a script's comment, a row of the table, a name inside a longer word, every word in capitals and in small letters, the root README's two sentences in another page, the check's list or the read page's line in another file) and left alone (a file's extension, a review line, a line pointing at the tool's half by its path or at a tool's dot folder, the root README's two sentences, the check's own list, the LICENSE, the read page's line, a file outside the method's half), a finding naming its file, line and word; then the check over the method's half | — |
| C-5.8 | the gate's own cases: 10 cases · output (two steps writing one folder never overlapping, a step writing another folder beside one of them, a step naming no place beside none, by the start and end each wrote; a step listed second finishing first, the record and the printed blocks still in the list's order; `-Jobs 1` giving the record and the last lines the default gives, nothing overlapping) | — |
| C-6.1 | the gate's pages counts step: 5 cases · input (a count of cases in a quoted line, of steps in words) and left alone (a coverage kind's count, a count named right after it, a run log row and a code block); then the check over every tracked page | — |
| C-6.2 | the gate's pages paths step: 4 cases · input (a path there, a path missing, one read from the page's folder) and left alone (a placeholder, a pattern, `target/`, a machine's folder, a `kit: use` line); then the check over every tracked page | — |
| C-6.3 | the gate's pages coverage step: 13 cases · input (a contract and its validation agreeing; a clause with no row, a row with no clause, a clause with two rows; a part cut in pages agreeing, a subject opening on `1. Role` agreeing, a page's clause with no row in its own validation, a page's sections leaving its ten, a section `4` in a subject, two pages sharing a ten, a page's step outside its hundred, a root step of 100 or over, a page with no README or no validation beside it); then the check over every tracked pair | — |
| C-6.4 | the gate's pages coverage step: 7 cases · input (a step cited not there, a ticked step, a step of another page; in a part cut in pages, a frame's table citing its subjects' steps and a subject citing a frame's step and another subject's, both agreeing, a step cited in the hundred of no subject, a step not where its number says); then the check over every tracked pair | — |
| C-7.1 | each project's gate | H-4 |
| C-7.2 | each project's gate | H-4 |
| C-8.1 | the review report (a file without it is `no line`) | H-2 |
| C-8.2 | — | — |
| C-8.3 | — | — |
| C-8.4 | 7 checks · fixtures (an answer under the road file's name, quoted, in other capitals, from `docs/road.yaml`; the same line with no road file; a note under another name with no answer and with the agent's; his ok under a named answer) | H-5 (a note of yours and its answer in a document) |
| C-8.5 | the gate's history step: the check over every tracked page, and its cases · input (a pass number, a revision, a date, a quotation, a review line holding an update, a pass or a third date) and left alone (a review line with its two dates and the mark, a run log row, a code block) | H-1 |
| C-8.6 | the gate's history step: 2 cases · output (two threads counted, the step green; an answer under the road file's name opening none) | H-1 (the count in the history line) |
| C-9.1 | 6 checks · input (which pages are listed; a part cut in pages, each page's three pages listed with their states), and the gate's review step | H-2 |
| C-9.2 | 7 checks · output (each state, each mark, a word that is no mark) | H-2 |
| C-9.3 | 2 checks · output (the summary's counts, never a red) | H-2 |
| C-9.4 | 13 checks · fixtures (the text changed, a mark committed the next morning, the review line reworded, blank lines only, the hour from the record and without one) | H-5 |
| C-9.5 | 13 checks · fixtures (a note added, a note answered, his ok under the answer; an answer under the road file's name, a note under another name) | H-5 |
| C-9.6 | 9 checks · fixtures (a clause added, removed, reworded; the wording only) | H-2 |
| C-9.7 | 8 checks · output (the data's form, nothing written, nothing of the repository read run) | — |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
