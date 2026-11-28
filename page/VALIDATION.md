# page — validation

> written by the agent 2026-11-04 · reviewed by the owner: not yet

Human file; format: `../method/contract_spec.md`.


This part is validated two ways:

- **By the gate**: `page/test_page.ps1`, for what a look cannot show, what the generator reads and writes and the shape of the template. Promise by promise, it is in the table at the end.
- **By hand**: the steps below, in a browser, on a sample repository made for the walk. It is the same at each run, so a step reads the same any day, and no step reads or changes this repository. The steps follow the screens, in the order you meet them: the Dashboard, Parts, Growth and tokens; the ones that need only a terminal stand first and last.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in about a quarter of an hour.
2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File page/walk_sample.ps1 -Open`.
   - See: a page titled Sample opens in the browser, the agent's eye before its name. Every step below is walked on that page and on its folder, `target/walk-sample`.

## The page made, in the terminal

- [ ] **H-1** The page is made from a repository, changes nothing in it, and two runs at once both end whole.
  It proves C-4.1, C-4.8 and C-9.1: the page tells the gate's run as recorded, writes under `target/` only and never half a file, so what you read is never a stale or broken page.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File page/project_view.ps1 -Json -Html -NoTokens -Root target/walk-sample -Open`.
     - See: the page titled Sample opens again.
  2. In the browser, read the page's head.
     - See: the agent's eye, then `Sample`, `gate green` and a day at the left; `main · made` and today's hour at the right.
  3. In the terminal, run `git -C target/walk-sample status --short`.
     - See: no line: making the page changed nothing in the repository it read.
  4. Open a second terminal at the repository root, and run the command of 1 in both, one right after the other.
     - See: both runs end printing their two paths, a `project_view.json` and a `project_page.html`.
  5. In the terminal, run `dir target\walk-sample\target`.
     - See: no file whose name starts with `.tmp-`.

## The Dashboard

- [ ] **H-3** The parts' table says each page's state in signs the page names, and a family of parts folds into one row.
  It proves C-6.2, C-6.3, C-6.6 and C-6.7: a sign means the same thing on every row, and parts that live together or are set aside never crowd the table.
  1. On the Dashboard, read the two lines under the parts' table.
     - See: every sign drawn in the table is named there: ok, changed since your mark, never read, nothing run, every step run, a step failed, a stage reached or not, a family.
  2. Read the row of `alpha`, then open `target/walk-sample/alpha/README.md` and read the line under its title.
     - See: three green cells, a green check on its validation (every step run), desk filled, bench and locked hollow, and 0 in its two last columns; the file's line says reviewed by the owner, a day, `ok`.
  3. Read the rows of `beta` and of `gamma`.
     - See: `beta`, an orange contract, a green README, a cross on its validation (a step failed), its three rings hollow, 3 to read and 2 owed; `gamma`, three grey cells, a beaker (nothing run), 3 and 1.
  4. Rest the mouse on "the three tools".
     - See: why the three are one row (they share the folder `tools`), and the word that changes it (`family:` in the table).
  5. Click "the three tools".
     - See: `tool_one`, `tool_two` and `tool_three` as rows. The family's orange contract and its 1 to read were `tool_two`'s; the two others are all green.
  6. Click `show` on the line "parked", then on the line "not ours".
     - See: `old`, then `vendor`, each a grey row counted in nothing.
  7. Press F5.
     - See: the family is still unfolded; the two lines "parked" and "not ours" are folded again.
- [ ] **H-2** The Dashboard holds the parts, then what is yours to do, with the road beside it.
  It proves C-5.2, C-9.2, C-9.5 and C-9.6: the screen that opens says where each part stands and the few things worth your time now, in the order to take them.
  1. In the browser, on the sample's page, read the Dashboard from the top.
     - See: the parts' table first; under it "the agent's pick · 5 left" at the left and "The road" at the right.
  2. Read the pick.
     - See: six lines: Walk, "Walk the sample's page", 10 min; Decide, "Decide where beta goes next", 5 min; then four pages marked Read: `beta/README.md`, "answers your note, waits for your word", in orange; `beta/CONTRACT.md`, "its promise C-4.2 changed since your ok"; `gamma/README.md`, "never read"; `alpha/README.md` greyed, with "done".
  3. Open `target/walk-sample/road.yaml` and read its `now:` and its `pick:`.
     - See: the same two moves and three pages in the same order. `beta/README.md` is not in the file: a page that answers you is put on top by the page itself.
  4. Read the road, at the right.
     - See: Now, "The sample walked by hand", with its since; Next, "Beta's failed step fixed" and "Gamma's pages read"; Later, "Alpha validated" and "The tools' family released"; then one line, Done, with how many are done and their two days.
  5. In the address bar, add `#road` at the end of the address (after `project_page.html`), press Enter, then F5.
     - See: the Dashboard, since the page has three tabs: Dashboard, Parts, Growth and tokens.
  6. Narrow the window, slowly, down to a third of the screen.
     - See: somewhere past half a screen the road goes under the pick; narrower still, the parts' table scrolls sideways inside its box and the page itself does not.
- [ ] **H-8** The page lists what the method's review report says waits for you, and nothing else.
  It proves C-5.1: one judge, the method's report; the page only shows it. How the report judges a page is walked in the method's validation.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/checks/check_reviews.ps1 -Root target/walk-sample`.
     - See: one row a page of the sample: `beta/CONTRACT.md` says `changed since`, and under it `clauses: C-4.2 reworded`; `beta/README.md` says `answered`; the three pages of `gamma` say `never reviewed`; the three of `alpha` say `reviewed` and `ok`.
  2. In the browser, read the row of `beta` in the parts' table against those rows.
     - See: its contract cell orange (changed), its README cell green (your ok holds, and it answers you), its "to read" 3: the contract that changed, the README that answers you, the validation never read.
  3. Read the rows of `gamma` and of `alpha` the same way.
     - See: `gamma`, three grey cells and 3 to read; `alpha`, three green cells and 0.

## Parts

- [ ] **H-4** Parts shows one part at a time, the next thing for you first.
  It proves C-6.4, C-6.5, C-9.1, C-9.3 and C-9.6: the steps a part owes come from its run log, so the page never invents a step or forgets one.
  1. Click the tab Parts.
     - See: the parts listed at the left by stage, an orange dot before each part with a next thing, `beta` chosen.
  2. Read the right side.
     - See: first "Next for you: read beta/CONTRACT.md · its promise C-4.2 changed since your ok"; under the name, `design · edits open · 40 lines · 3 clauses`; `CONTRACT.md`, changed since your ok, with its day and hour; `README.md`, "answers your note"; `VALIDATION.md`, "never read".
  3. Read "By hand" and what is listed under it, with `target/walk-sample/beta/VALIDATION.md` open at its run log.
     - See: H-3, "Beta names what it cannot read.", failed, with its day, as the log's last row for it says; H-1, "Beta reads the sample's table.", changed since its run, to run again; H-2, "Beta writes its file whole.", plain: the log has no row for it.
  4. Click `gamma`, then `alpha`.
     - See: "Next for you: read gamma/README.md · never read"; then "Next for you: nothing waits for you here".
  5. Press F5.
     - See: the address ends in `#parts/alpha` and `alpha` is still chosen.

## Growth and tokens

- [ ] **H-6** The code over time is your project's, from its first real week to the agent's target.
  It proves C-7.1 to C-7.5 and C-9.4: the chart ends on the lines the tree holds today, and what is hidden or switched off is named, so the picture never lies by leaving something out.
  1. Click the tab Growth and tokens and read the first box, at the left.
     - See: `649 lines today`, `+10 this week`, a mean a week and a month, and `since` the first week that holds real lines.
  2. Read the chart's right end against "lines today".
     - See: the areas end level with 649.
  3. Read the dashed line and the sentence under the chart.
     - See: "the agent's target: 1,149" with a day three weeks ahead, said as cut on the axis, and the target's note under the chart.
  4. Read the bar under the chart and the grey lines under it.
     - See: front 220, docs 254, yaml 63, scripts 95, other 17, which add up to 649; then `hidden: notes 40 lines` and `not ours: 150 lines`, naming `vendor`.
  5. Click `docs` in the legend, then click it again.
     - See: first it is struck through, gone from the chart, "lines today" reads 395, and a line names it as off; then it is back, and 649.
  6. Click `1 month` above the chart, then press F5.
     - See: the chart starts a month back, and still does after the reload.

- [ ] **H-7** The tokens say what this project consumed, by thread and passes, by model, by session.
  It proves C-8.1, C-8.2, C-8.4, C-8.9, C-8.10, C-8.11 and C-9.4: a figure is this project's, never the account's, and a session's cost reads next to what it was about.
  1. On Growth and tokens, read the second box, at the left.
     - See: three figures, `$3.00` today, `$12` the last seven days, `$20` since the first day, each with its tokens in, out and read from the cache in grey; then two layers with their totals, the passes the agent launched, `$2.00`, and the agent's thread, `$18`.
  2. Click `by model`, then `thread and passes`.
     - See: the layers become the models, their totals still adding up to $20; then back.
  3. Click `tokens`, then `dollars`.
     - See: the bars and the two layers' totals in tokens, 2.1 M for the passes and 19.2 M for the thread; the three figures at the top keep their dollars, their tokens being the grey lines; then back.
  4. Click each range above the bars in turn.
     - See: a bar a day for 10 and 30 days, a bar a week for 6 months and All.
  5. Read "The sessions".
     - See: six, the newest first. The first: "build the walk's sample, check the walk's sample", 2 passes, $1.00, $2.00, $3.00. The last: "The sample's first session", 1 pass, $1.00, $3.00, $4.00. The four between: "the thread alone, no pass".
  6. Click the first session.
     - See: its two passes, one by one.
  7. Open `target/walk-sample/road.yaml` and read its `sessions:`.
     - See: one subject, "The sample's first session": the session the agent named carries it, and the newest, which it did not name, took its passes' names.

## The prices, in the terminal

- [ ] **H-10** The prices come from the pricing page, shown before they are written. It needs the network, and writes into a copy.
  It proves C-8.3, C-8.5, C-8.6 and C-8.8: a price is read off the page, never typed, and you see what changes before anything is written.
  1. In the terminal, run `Copy-Item page/rates.ps1 target/walk-sample/rates.ps1`.
     - See: nothing; the copy is the file the next moves read and write.
  2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File page/update_rates.ps1 -RatesFile target/walk-sample/rates.ps1`.
     - See: one line a model (`same`, `changed` with the old rate then the new, `new`, `gone`), and a last line saying how many would change and to run with `-Write`.
  3. In the terminal, run the same command with `-Write` at its end.
     - See: the same lines, then that the table is written.
  4. In the terminal, run `git status --short page/rates.ps1`.
     - See: no line: the real table of prices was not touched.

## The app's status page (yours only)

none

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow the screens; this table follows the contract, promise by promise. What needs the extension (the refresh icon, the page under its policy) is walked in the extension's validation. One line a promise: what is checked, then how many checks and of which kind. The kinds: **input**, what it reads; **output**, what it shows or writes in its data; **writes**, what it changes in a file; **fixtures**, a made-up repository or file under `target/`; **template**, the text of the page's template. A few more checks hold no promise: what left the page stays out of it.

| Clause | What is checked | Automated | By hand |
|---|---|---|---|
| C-4.1 | written only under the folder named, a relative one too; two runs at once seen by hand | 2 checks · writes | H-1 |
| C-4.2 | the names as written on your page, replaced or stopped on the public copy | 2 checks · output, and the generation's own stop | H-1 |
| C-4.3 | a pick entry in the agent's own folder left out | the pick's check of the entries left out (C-5.2) | — |
| C-4.4 | a token log that fails, no review check of its own, a transcript it cannot open: each said in words | 3 checks · output | — |
| C-4.5 | a row it cannot read, or one leading outside the repository, named by its line | 1 check · input | — |
| C-4.6 | a review check planted in the repository read never run | 2 checks · input | — |
| C-4.7 | the data block whole; the colour check; the real page under the extension's policy | 4 checks · output and fixtures, the gate's colour step, the extension's own check | the extension's walk |
| C-4.8 | the walk's sample: made under `target/` and nowhere else, the same data at each run, every state a step shows | 16 checks · fixtures | every step |
| C-5.1 | each page shown as the report judges it, the pages that wait exactly the ones it lists; unchanged, changed, never read | 9 checks · output | H-8 |
| C-5.2 | the pick's order, cut at ten, done pages, an answer on top, entries left out | 6 checks · output | H-2 |
| C-5.3 | without a pick, the two groups: a rework, an answer, a clause changed against wording changed | 5 checks · output | — |
| C-6.1 | a row older than its code; a row read whatever its quotes, its comment or its indent | 3 checks · input and output | — |
| C-6.2 | each page's look, the run's words, the legend naming every sign | 3 checks · output and template | H-3 |
| C-6.3 | the rings, seen against the marks | — | H-3 |
| C-6.4 | a range, a step never run, each verdict word, an unknown one | 5 checks · input | H-4 |
| C-6.5 | a failed step and its date, a waits-on line, a step changed after its run, one unchanged | 5 checks · input | H-4 |
| C-6.6 | a parked part and a row not ours quiet | 2 checks · output | H-3 |
| C-6.7 | a family by folder, by the names' start, by `family:`, out of any by `none`; their order; the fold and what it says | 7 checks · output and template | H-3 |
| C-7.1 | the kinds, the patterns, the files never counted, the weeks equal to the tree when files move | 25 checks · fixtures | H-6 |
| C-7.2 | the paths not ours apart, a kind and a folder hidden, a bad hide key named, moved lines named where they land | 7 checks · input | H-6 |
| C-7.3 | the kinds' buttons, kept for the project | 1 check · template | H-6 |
| C-7.4 | the first real week, the two means, the bar in view | 4 checks · fixtures and template | H-6 |
| C-7.5 | the target as written, none without one, further than a fifth, its label | 4 checks · output and template | H-6 |
| C-8.1 | this project's messages, its passes, a project with none, a message counted once | 6 checks · output | H-7 |
| C-8.2 | a pass told from the thread in the logs and the data, the two layers, a pass priced by its own models | 4 checks · output and template | H-7 |
| C-8.3 | each model at its own price, a cache write by its kind | 5 checks · output | H-10 |
| C-8.4 | an unpriced model at $0, named in the logs and the data | 4 checks · output | H-7 |
| C-8.5 | same, changed, gone, unpriced; the count; a price's digits; nothing written | 5 checks · output | H-10 |
| C-8.6 | only the table and the day written, a second write changing nothing | 3 checks · writes | H-10 |
| C-8.7 | each refusal, the file left byte for byte | 8 checks · input | — |
| C-8.8 | the lowest tier taken, the models gone kept and priced | 3 checks · writes | H-10 |
| C-8.9 | the three figures, their tokens apart, their spacing | 5 checks · output and template | H-7 |
| C-8.10 | the models' order, the two switches kept | 2 checks · output and template | H-7 |
| C-8.11 | a session cut at an hour's pause, its sums, its passes, its subject from the road file or from the passes, the list | 10 checks · output and template | H-7 |
| C-8.12 | the finished days written oldest first, today left out, a second run adding nothing, a new day added at the end, a day written kept as it is, an unpriced model at $0, the record's default place | 9 cases · writes and fixtures | — |
| C-9.1 | The agent's eye in the head; the refresh icon and the link to what changed hidden without a host; the branch; the names from the road file, else the folder's and the agent | 9 checks · template and output | H-1, H-4 |
| C-9.2 | the moves read; the pick's list and its seven lines; the Dashboard's order | 6 checks · input and template | H-2 |
| C-9.3 | the next thing: a picked page, an answer, a step to walk again, a step never run, nothing | 8 checks · output and template | H-4 |
| C-9.4 | the ranges and the units; a chart drawn only in its tab | 3 checks · template | H-6, H-7 |
| C-9.5 | the road one line each, the done on one line | 1 check · template | H-2 |
| C-9.6 | three tabs, the address with its part, an address of a tab gone to the Dashboard | 5 checks · template | H-2, H-4 |


## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
