# Contract spec — how a part's three pages are written

> written by Lorisse 2026-09-22 · reviewed by the owner: 2026-12-05, ok

Every part carries three pages. The agent writes them and the owner reads the three, in this order: `README.md` (how the part is built), `CONTRACT.md` (what it promises), `VALIDATION.md` (how each promise is checked, and when it last passed). They are the owner's whole view of the part: the owner trusts it through them, without reading its code. So they are written for a person: short, true, in plain words. This page is their format: for each of the three, a template, then its rules.

The words used here:

- **A part** is a row of the table (`status.yaml`) with its folder, whatever the stack.
- **Its stage** is how far the proof has gone, written on its row: `design` while it is being written and nothing is frozen; `test` once it is built and being walked, some steps passing and others still waiting or failing, and from then on its ids never change; `validated` once every step has passed and the owner has said so. A lock is not a stage: it is a right, in the table's `edits` column, and the owner may lock a part at any stage. The table's header says the rest (`status_header.yaml`).
- **The review state** is never typed in the table. It is the owner's mark on each page's review line: read, ok or to rework, with the date (`review_line.md`). A page marked to rework, with the owner's `// ` notes in it, is what the agent acts on.

## README.md — the two kinds

- **A part's README is a map.** It is for whoever reads the code once with this page as the only map: what is where, never why. The template and the rules below are the map's.
- **A way in** is the README at a repository's root, of a thing a person installs, or of a folder that is read rather than run (rules, pages). It says what the thing is, what is in it, how to start and where to read next, and nothing of how it is built. Its template is the second one below.

## README.md — template

````markdown
# <part> — <what it does, one line>

> written by <who> <date> · reviewed by the owner: not yet

<One paragraph: what the part is and who calls it.>
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words
- **<noun>**: <one line>

## The folder layout
```text
<part>/
├── <file>        <what it holds, one line>
└── <folder>/     <its files, named where their order matters>
```

## The flow
```text
<where it starts> ── <what travels> ─▶ [ <who>: <what it does> ] ─▶ [ <who>: <what it does> ] ─▶ <where it ends>
<where it starts> ◀── <what comes back> ── [ <who>: <what it does> ] ◀─ [ <who>: <what it does> ] ◀─ <where it ends>
```
1. **<who> ─▶ <who>**: <what happens there, in plain words>

## The API
- **<a consumer>**: <the entry points it uses, names only>

```text
<the command that runs it>
<the command that runs its tests>
```

## Chosen, not promised
The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.
- <a setting>: <its value>, <what it is for>
````

## README.md — a way in

````markdown
# <the thing> — <what it is, one line>

> written by <who> <date> · reviewed by the owner: not yet

<One paragraph: what it is and whom it is for.>

## The words
- **<word>**: <one line>

## What is in it
<its folders or its pieces, one line each>

## Where to start
1. <the first thing to read or to run>
2. <the next>
````

Of the rules below, a way in keeps the first (true to what it describes), the words, and the length.

## README.md — rules

1. **True to the code.** Every name the page quotes exists in the code, and the page is written after reading the code, never from the contract or from memory. The owner reviews the part through its pages: a README that is wrong makes the review wrong.
2. **The same opening and the same sections, in the same order, in every part**: the template's. A reader finds the same thing at the same place. After the API, when the part has one: the tool, device or protocol it drives.
3. **The words**: the three to six nouns a reader meets in this part, one line each, in the order they are met. The part's words, never the language's: "a job is what a step does" is one; "a module" is not.
4. **The folder layout**: a text tree in the order things load or run, one line a top-level file. A folder's files are named only where their order matters; the tests take one line.
5. **The flow**: a drawing of the paths a call or a run takes, one line a path, under eight lines. A line says where the path starts and what travels, then one box an actor, `[ who: what it does ]`, to where it ends. A path that comes back is a line of its own, its arrows reversed, so the two ends line up; a fault path is one more line, starting at what raises it. No branch is drawn down the page, and no name of a signal, a flag or a function stands in the drawing: those are for the numbered lines under it, or for the code. Then at most five numbered lines in plain words, each opening on the boxes it explains.
6. **The API**: one bullet a consumer, the entry points it uses, by name only. Then the commands that run the part and its tests. Where the consumer is a screen, a table of one row a screen: what it asks, what it is told.
7. **Chosen, not promised** is the last section. It holds the choices of the build: the settings with their values, the exact names and formats, the mappings, the measured numbers. They work, and the contract does not promise them: another choice can be made later without the contract changing.
8. **What it never holds** has its place elsewhere:

   | Not in the README | Goes to |
   |---|---|
   | why it is built so | the contract |
   | how it came to be, a date | git |
   | the tests themselves | the validation |
   | what each screen does, the owner's walk | the contract and the validation |
   | what a function does, line by line | the code's own comments |
   | a paragraph that argues | nowhere |

9. **Under eighty lines.** A longer one is a list of everything that was built: cut it back to the map. No gate fails a README; the owner's read does.

## CONTRACT.md — template

The contract is what the part promises, and nothing of how. It reads top to bottom as the template shows: what the part is, what it does and what it leaves to others, what it needs, then its promises theme by theme, the odd cases, and what is wanted but not promised yet.

```markdown
# <part> — contract

> written by <who> <date> · reviewed by the owner: not yet

## 1. Role
<one paragraph: what it is, for whom, on what platform>

## 2. Does and does not

Does:
- <what it offers, in words>

Does not:
- <thing> → `<part that owns it>`
- <thing> → nobody, by decision: <why, in a few words>

## 3. Depends on
`<part>`. Nothing else from the repository.

## 4. <Theme>              (one section per theme, 4, 5, 6 …)
<What we want and why, in a sentence or two.> The clauses: <what the first holds> (C-4.1), <what the second holds> (C-4.2).
- **C-4.1** <one promise, in one or two short sentences>
- **C-4.2** <the next>

## <n>. Behaviour
| Situation | Reaction |
|---|---|

## <n>. Wanted, not promised yet
- <intent, one line>
```

## CONTRACT.md — rules

1. **A clause is a promise a person can check** from the terminal, a client or a file, without reading the code: one promise, in one or two short sentences.
2. **A clause would still be true if the part were written again from nothing.** That is the test for every clause. What would change with the code (how things are wired, a value someone tunes, the wording of a message, how a thing looks or is stored) describes the build and goes to the README. "What is saved is still there after a restart" is a promise; "it saves every 30 seconds" is a setting. So the contract names no function, type, flag or file; a file format the part writes or reads is a promise and may be spelled.
3. **A clause names who acts**: the owner, the agent, the part, another part by its name. Never "you", "he" or "we": a contract is read by more than one person, and each must know who is meant.
4. **Each theme opens with what we want and why**, then says in a few words what each clause holds, with its number: "a number nobody updates (C-6.1), a file that moved (C-6.2)". A reader knows what the clauses are about before reading one. Then the clauses.
5. **Role is one paragraph**: what the part is, for whom, on what platform. A Role that needs two sentences of purpose is two parts.
6. **"Does:" opens the first list and "Does not:" the second**, each as its own paragraph, a blank line before it and its list after it: a reader knows which list this is, and without the blank line a markdown renderer folds the word into the last bullet above. A line of "Does not" names the part that owns the thing, or says that nobody does, by decision, and why: there is no other place for a non-goal.
7. **Depends on** names the parts and the tools the part cannot run without, and nothing else.
8. **What another part owns is named, never restated.** A part that follows the method's review line or its notes says so and names the page.
9. **Behaviour holds the odd cases**, one row each: the situation as a person meets it, then what the part does. A row is a promise and passes the same test as a clause: it names no file, flag or variable.
10. **No status in the contract**: no tick, date or verdict. That is the validation's, one row a clause.
11. **Intent with no code behind it** goes to "Wanted, not promised yet", never into a clause. An issue found on a locked part is another thing: it goes to the project's backlog, a page at the project's root with one row an issue (`| Part | Issue | Found |`), and is fixed when the part is reopened.
12. **The sections come in the template's order.** An empty section stays, with "none".
13. **The ids hold.** `C-<section>.<n>` is never renumbered once the part has left `design`; while it is in `design` the ids may change. A new clause goes at the end of its section, a new theme after the last theme.
14. **Human-sized.** A contract the owner does not read to its end promises nothing. A contract past a few themes and a few dozen clauses is cut. Where the code can be cut with it, it becomes several parts, each with its own three pages. Where the code is one piece, the part stays one and its contract is cut in pages (rule 15).
15. **A part cut in pages.** The three pages stay at the part's root, as the frame, and the table keeps one row. The frame's contract says the role, what the part does and leaves, what it depends on, and names each page below with what that page promises; it holds no clause of its own. Beside the frame a folder `specifications/` holds one folder a subject, and a subject that has a contract has its three pages: a `CONTRACT.md` of ten to twenty short clauses with its own Role, Does and does not, Behaviour and Wanted; a `README.md`, the map of the files that serve that subject; a `VALIDATION.md` (its rule 14). The code is not moved. A subject's contract opens as any contract does (`1. Role`, `2. Does and does not`, `3. Depends on`); its themes and what follows them take one ten: the first subject's are `10` to `19`, the second's `20` to `29`, so `C-22.1` reads as the second subject's at a glance. The frame's README stays the map of the code as a whole.

## VALIDATION.md — template

The validation is where the owner sees the promises hold. The page reads top to bottom as the template shows: the last run first (is everything fine, or is something waiting), the ways the part is validated, what to do before starting, the steps, then the table for the gate and the run log. Two pages to look at: `page/VALIDATION.md` for a screen, `method/VALIDATION.md` for a terminal.

```markdown
# <part> — validation

> written by <who> <date> · reviewed by the owner: not yet

| Last run | Where it stands | Waiting on |
|---|---|---|
| <date> | <the steps that run walked; the steps left out or to walk again> | <what waits on the owner, or nothing> |

This part is validated two ways:

- **By the gate**: <which cases, one sentence>. Promise by promise, it is in the table at the end.
- **By hand**: the steps below, <where they run>, on <the sample>.
- **On the bench** (a part with hardware; the sentence above then says three): the `R-n` steps, on <the board and its setup>.

## Before you start

1. In a terminal at the repository root, run `<the gate's command>`.
   - See: its last line, `<the green line>`.
2. In the terminal, run `<the command that makes the sample>`.
   - See: <what it prints>.

## <A screen, or a thing run>

- [ ] **H-1** <what the step shows, one line>.
  It proves C-4.1 and C-4.2: <why it matters>.
  1. <one thing done, the command whole>.
     - See: <one thing seen, quoted>.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here, and for the agent; nothing here is the owner's to read.

| Clause | What is checked | Automated | By hand |
|---|---|---|---|
| C-4.1 | <the promise in a few words> | 3 checks · input (a bad file, an empty one, a missing key) | H-1 |
| C-4.2 | <the promise in a few words> | — | H-1 |

## Run log
| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
```

A step, as it reads:

```markdown
- [ ] **H-2** The review report gives each document one row: its state, then your mark.
  It proves C-9.1 and C-9.2: you see at a glance which documents wait for you.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/checks/check_reviews.ps1 -Root target/walk-sample`.
     - See: one row a document. The three of `alpha` say `reviewed`, a day, `ok`.
  2. Read the last line.
     - See: `reviews: 19 file(s): 12 reviewed, 2 changed since, 5 never reviewed`.
```

## VALIDATION.md — rules

1. **A part's validation walks that part alone.** Another part may be a tool to set a state; it is never the thing checked. A step that checks another part moves to that part's page.
2. **A walk runs on a sample made for it.** One script makes it, the same at each run. No step depends on the day, on the state of the real repository or on the owner's real marks, and no step changes them: the walk can be run at any time. On the bench the sample is a setup: "Before you start" names the board, its wiring and what is flashed on it.
3. **The last run is one row, true for the whole page.** A run seldom walks every step: "Where it stands" names the steps that run walked, then the steps left out and the ones to walk again.
4. **The ways it is validated are said once**, at the top, never under each step: by the gate (which cases, in one sentence); by hand at the desk (where the steps run); on the bench, when the part drives hardware (the `R-n` steps, and what they need).
5. **The steps follow what the owner does, not the contract.** For a screen: the screens in the order they are met, one heading a screen. For a terminal: one heading a thing run. The contract's order lives in the table at the end.
6. **A step is a title, what it proves, then moves.**
   - the title, a checkbox line: `- [ ] **H-n** <what the step shows, one line>`, written exactly so: scripts find the steps by that shape;
   - under it, one sentence: "It proves C-x and C-y: why it matters", what would go wrong without it;
   - then numbered moves, each one thing done and, under it, `- See:` one thing seen.
7. **Every move is asked the same way.** "In the terminal, run `<the command, whole>`." "Open `<file>` as text." Nothing to guess, nothing to put together from two lines.
8. **A See says what is there.** The line quoted, or what is on the screen. Never an absence ("no icon beside it"): what must not be there is the gate's to check. Never a count of steps or of cases: it goes stale.
9. **By hand is a walk, not a list.** Fifteen minutes, a dozen steps at most, each one a thing a human must see or hear (a look, a sound, a phone width, a real server). A step a test can prove is not a by-hand step: it becomes a test, or goes. A new feature replaces or reworks a step, never pushes past the dozen: a list nobody runs validates nothing.
10. **A step that cannot be run says so**: `- Waits on:` what it needs (a sample to grow, an adapter, a board, another person), in place of its moves. The line goes when the step is run.
11. **One row a promise, for the gate**, in the table at the end; nothing there is the owner's to read. The table never names a test: its Automated column says a count and a kind ("3 checks · input (a bad file, an empty one, a missing key)", "the gate's step 2", or "—"). A clause with no automated test has a by-hand step, on purpose, and the row says so.
12. **The run log is the only status**: date, who, which steps, verdict, one short line of what the next pass must know. No tick lives anywhere else. A failed try and its fix the same day are one row, the fix's.
13. **The ids hold.** `H-n` needs no hardware, `R-n` needs the bench; never renumbered once the part has left `design`; in `design` the list is rewritten clean, no "retired" step.
14. **In a part cut in pages** (the contract's rule 15), each subject has its own validation beside its contract: its steps take the hundred that matches its ten (`H-101` and `R-101` for the first subject, `H-201` for the second), and its table has one row a clause of its own contract. The frame's validation keeps the steps that walk the part as a whole, numbered under 100 (`H-001`, `R-001`), and a table that sends to each subject's validation. A step's number says where it lives, so a row of any validation of the part may cite a step of another: one under 100 is the frame's, one in a hundred is that subject's. A subject with no step of its own says so.

## The tests behind a validation

- **A test a row counts is locked**: it exists, and it is never edited to make a change pass, unless its clause changes in the same pass.
- **A test says what it proves, not how.** The sentence a suite prints first names the thing checked and why it matters, in the operator's words ("the decoder gives the example file's 25 lines back exactly, even when the bytes arrive 100 at a time, as a serial port cuts them"); the mechanics stay in the lines under it. Two sentences at most.
