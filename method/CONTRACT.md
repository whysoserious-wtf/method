# method — contract

> written by the agent 2026-11-04 · reviewed by the owner: 2026-12-03, to rework

// C'est pas une redite ici le your mark ?
// agent: it is, in the reader's head: it shows this line, then your mark again. The reader will show the second only when it differs from the file.

Human file; format: `contract_spec.md`. The part is in `design`: ids may still change. Covers the review line, the review report, the copies check, the comment rule, this repository's gate and the checks that keep the pages true; the hooks have their own contract (`hooks/CONTRACT.md`).

## 1. Role

The master copy of the pieces every project shares (the contract spec, the review line, the table's header, the checks), and the checks that tell you which documents you have not read since they changed, which of a project's copies differ from the master, and whether its comments stay short. Its conventions live in the files only, whatever the stack and whatever program shows them: the review line and its marks, your `// ` note and the `// agent: ` answer under it, the three documents of a part, the table.

## 2. Does and does not

Does:
- keeps one master copy of each shared piece in this folder: a project copies it and never edits its copy, so every project works by the same rules
- tells you, each time a project's gate runs, which documents changed since your read, with your mark, and which of the project's copies differ from the master; it never stops the gate

Does not:
- enforce an edit state or log a prompt → `method/hooks`
- install anything on a machine → `install`
- show a document, or write a mark or a note for you → the reader you use (the README names today's)
- hold a project's own documents (dev guide, conventions) → each project
- read or answer the feedback notes of an app → the feedback skill (`.claude/skills/feedback`), which has its own contract

## 3. Depends on

Windows PowerShell 5.1, git. Nothing else.

## 4. The copies check

When a project copies a piece of the method and one side changes later, the two drift apart: this check tells the project which copies differ, so a port is done or a rule learned there is brought back here. It lives here because the master copies do. The clauses: what is compared (C-4.1), what it prints (C-4.2, C-4.4), a machine without this repository (C-4.3), the pages read and never copied (C-4.5).

- **C-4.1** Each master piece is compared with the project's copy, line endings ignored; for the table only its comment lines at column 0 count (the head above the rows and the explanation under them), the rows being the project's.
- **C-4.2** Each pair gets one row: `same`, `differs (+N -M lines)`, `missing here` or `missing in the method`; asked for a summary, one line of counts; it never turns the gate red.
- **C-4.3** On a machine without this repository, it prints one line saying so and never turns the gate red.
- **C-4.4** It prints the method's revision (the `revision:` line of `README.md`, `r?` when missing) above its rows and in its summary, so a project's gate says which standard it was compared with.
- **C-4.5** The two process pages of this folder, how a screen is reviewed on a canvas (`design_review.md`) and how feedback is taken in an app (`feedback.md`), are read by a project, never copied, and the copies check names neither.

## 5. This repository's gate

We want one command that says this repository is green, and a record the project page reads. The clauses: the one command (C-5.1), its record (C-5.2), no watched name shipped (C-5.3), every script read as written (C-5.4).

- **C-5.1** The gate is one command. It runs every check this repository has, in a fixed order, stops at the first red and prints that check's name last.
- **C-5.2** Each run writes `target/gate.json`, small on purpose, the project page drawing its gate from it: `state` (green or red), `at` (when), `seconds` (how long), `quick` (the short run or the full one), `steps` (each check's name, state and seconds) and `tests` (how many cases each suite ran).
- **C-5.3** A watched name left in an exported file, the placeholders applied, is red; nothing is written outside `target/`.
- **C-5.4** Every script of this repository is one Windows PowerShell 5.1 reads as written, and it opens on its help block. A script that is not is named with its line, and the gate is red.

## 6. The pages stay true

The owner reviews the pages, never the code, so a page that says something false misleads him. The gate reads every page and turns red on the ways a page usually goes false: a number nobody updates (C-6.1), a file that moved (C-6.2), a promise with no check behind it (C-6.3), a check that cites a step nobody can walk (C-6.4).
// here we have the clauses. Why not in the other parts? Je croyais que dans les intros des contrats, on disait de quel numéro de clause ça parlait.
// agent: done: every section here now says what each clause holds, with its number, and `contract_spec.md` asks for it (its rule 3).

- **C-6.1** A page states no literal count of what a script prints or the page lists: a number before `cases`, `checks`, `steps`, `tests`, `calls`, `kinds`, `layers` (in digits or in words) or `files` (in digits) is red, named with its file and line. Left alone: a count whose things are named right after it, a coverage table's count of a kind (the count, a middle dot, the kind), a run log row, the review line, a `// ` thread, a fenced code block.
- **C-6.2** Every file a page names is there. A path written as code is looked for from the page's folder, its project's root or the repository's root; a missing one is red, named. Left alone: a placeholder, a pattern, a folder of a machine, what is made at run time (`target/`).
// backticked?
// agent: done: the word is gone: "every file a page names is there", a path written as code (between two backticks).
- **C-6.3** Every clause of a contract has one row in the table of the validation beside it. A clause with no row, a clause with two, a row naming a clause the contract lacks, or a contract with no validation beside it is red, named.
- **C-6.4** Every by-hand step a row cites is a step of that validation's walk, or of the validation the row names. A step cited that is not there, written twice or already ticked is red, named.
// ?!??
// agent: done: cut in two clauses: every clause has its one row in the validation (C-10.3); every step a row cites exists (C-10.4).

## 7. The comment rule

We want comments short enough to be read. A project's gate runs this check on its code; it lives here because its master copy does, like every check a project copies. The clauses: what counts as too long (C-7.1), when it is red (C-7.2).

- **C-7.1** In the swept code files (under every part of the table and the project's listed paths: Rust, C and C++, JavaScript and TypeScript, Vue, Python), a comment block longer than six lines, or a file's first block longer than ten, is one line naming the file, the line and the length; a section banner and fenced code in a doc comment do not count.
- **C-7.2** With a long comment, or no file found to check, it turns the gate red; otherwise it prints one green line.

## 8. The review line

We want every important document to say who wrote it and whether the owner has read it, in one line a script can read, and his notes on it answered in the file itself, so any reader, or a plain editor, shows the same thing. The clauses: the line and who writes it (C-8.1, C-8.2), a page a script makes (C-8.3), your notes (C-8.4, C-8.6), no history in a page (C-8.5).

- **C-8.1** Every page you review carries, under its title, the line `> written by <who> <date> · reviewed by the owner: <date>[, <mark>]`, with `not yet` in place of the date until you read it. The date alone says you read the page; `ok` or `to rework` after it is your word on it.
- **C-8.2** The date and the mark are yours alone. You write them by hand, you mark the page in the reader you use, or you tell the agent; in the last two the agent copies your mark into the file. A `// read` you leave as the page's last line counts the same. By itself an agent never dates a page: it writes only `not yet`.
// Or we ask the agent ?
// agent: done: the clause names the three ways: by hand, in your reader, or told to the agent, who writes your mark for you.
- **C-8.3** A page a script rebuilds, not written for you to review, carries `> generated by …` in place of the review line, and the review report leaves it out.
- **C-8.4** A note of yours is a line starting with `// ` in the document; an agent's answer is a `// agent: ` line right under it, the two one thread. Your go on an answer is `// ok` under it, or your Ok on it in the reader you use. An agent never removes your note by itself. A thread leaves the page when you remove it, when the agent has done what it proposed after your go, or when you ask the agent to clean the page.
// "An agent never removes your notes" : sauf si demandé. Mais après, comment on gère ça ?
// agent: done: the clause names the ways a thread leaves: you remove it, your `// ok`, or your ask to clean the page.
// Here for example, i did some goes, what do we do ?
// agent: done: your Ok in the reader counts as `// ok` (the clause says so now); the threads you okayed were done, so they left the page.
- **C-8.5** A page ships without its history: it says what is true today, never how it came to be. The gate reads every page and turns red on a pass number, a revision number standing for a change, a date, or words quoted as the owner's, and it names the file, the line and the word it found. Left alone: the review line (its writer and date, your date and mark, nothing more), the method's `revision:` line, a validation's run log, a code block.
// C'est quoi "a line starting `| 20`" ? Je sais pas ce que ça veut dire.
// agent: done: it was how the script finds a row of a run log (it opens on its date). The clause now says "a validation's run log".
// A line that breaks it turns the gate red, named with its file, its line and the kind of word. => Je comprends pas trop. Paragraphe pas clair.
// agent: done: rewritten: what a page never says, what the gate does when one says it (red, with the file, the line, the word), what is left alone.
- **C-8.6** Your notes left in a page never turn the gate red. The gate counts them and names each one, so you see which pages still carry a thread and close it.

## 9. The review report

We want to see at a glance which documents the owner has read since they last changed, without the gate ever failing on it, whatever the stack of the project. The clauses: the pages it covers (C-9.1), what a row says and the summary (C-9.2, C-9.3), when a page counts as changed or answered (C-9.4, C-9.5), what changed in a contract (C-9.6), the one judge (C-9.7).

- **C-9.1** The report covers the README, CONTRACT and VALIDATION of every part of the table (each row's path in `status.yaml`; listed even without a review line, as `no line`), `docs/*.md`, plus every other tracked markdown file that carries the review line of C-8.1.
- **C-9.2** Each file gets one row: its path, then its state, `reviewed <date>`, `changed since <date>`, `answered`, `never reviewed` or `no line`, then your mark: `read`, `ok`, `to rework`, or `-` when there is none or the word after your date is no mark. These marks are a part's review state; the table carries none.
- **C-9.3** Asked for a summary (the gate asks so), it prints one line in place of the rows, the counts of each state: `reviews: <n> file(s): <n> reviewed, <n> changed since, <n> never reviewed, <n> no line, <n> unknown mark`, the last figure the rows whose word after your date is no mark; whatever it finds, it never turns the gate red.
- **C-9.4** A page is `changed` only when its text differs from what it was at the hour of your mark. The review line, your notes, blank lines and trailing spaces do not count, so a mark committed later changes nothing. The hour comes from the record your reader keeps of your marks (`target/reading.json`); without one, it is the end of that day.
- **C-9.5** A page is `answered` when the agent answered a note of yours in it and you have not written `// ok` under the answer; it is said so whatever else its state.
- **C-9.6** For a contract that changed, the report says which: a clause (a numbered promise) added, removed or reworded, or only the wording around the clauses.
- **C-9.7** This report is the one judge of what waits for your read. Asked for it as data, it writes one entry a file: its state, your mark, the hour compared with, what changed. The project page, the extension and any other reader show that, and judge no page themselves; the readers that cannot run the check follow the same cases, kept beside it.

## 10. Behaviour

| Situation | Reaction |
|---|---|
| this repository elsewhere than `C:\software\lorisse` | `LORISSE_REPO` names it |
| a check run outside a git checkout | it falls back to the folder above its own |
| a review line lower than a page's first eight lines | it is not seen: the page reads as `no line` |
| an exported file missing | the placeholders step skips it, as the export does; so does the history step |
| a history word that is the thing itself ("a force push", "passes.json", the text of a feedback note) | the pattern is narrowed, never a file left out |
| `kit/placeholders.psd1` does not parse, or lacks its `replace` or `watch` key | the placeholders step is red with the parser's words; a file read as nothing would watch nothing |
| a count that is a real promise ("a comment block longer than six lines") | it is not a count of `cases`, `checks` or the like, and stays; a list's count is named in the page, or the page points at the script |

// lorisse??
// agent: a leftover of the workshop this came from: the folder and the variable are named after it. Both take the method's own name at the cut.

## 11. Wanted, not promised yet

- the copies check in this repository's gate, against the projects' copies
- decided at the stabilisation: whether the canvas review and the in-app feedback stay in the method or move to the projects that use them
- a coverage table's counts by kind checked against the counts its script prints

## 12. Non-goals

No check changes a file; none reaches the network.
