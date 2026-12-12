# method — contract

> written by Lorisse 2026-11-04 · reviewed by the owner: 2026-12-05, ok

Covers the copies check, this repository's gate, the checks that keep the pages true, the comment rule, the review line and the review report; the hooks have their own contract (`claude-code/hooks/CONTRACT.md`).

## 1. Role

The master copy of the pieces every project shares (the contract spec, the review line, the table's header, the checks), and the checks that tell the owner which pages changed since the last read, which of a project's copies differ from the master, and whether its comments stay short. Its conventions live in the files only, whatever the stack and whatever program shows them: the review line and its marks, the owner's `// ` note and the `// agent: ` answer under it, the three pages of a part, the table.

## 2. Does and does not

Does:
- keeps one master copy of each shared piece in this folder: a project copies it and never edits its copy, so every project works by the same rules
- tells the owner, each time a project's gate runs, which pages changed since the last read, with the owner's mark, and which of the project's copies differ from the master; it never stops the gate

Does not:
- enforce an edit state or log a prompt → `claude-code/hooks`
- install anything on a machine → `claude-code/install`
- show a page, or write a mark or a note for the owner → the reader the owner uses (the README names today's)
- hold a project's own documents (dev guide, conventions) → each project
- read or answer the feedback notes of an app → the feedback skill (`claude-code/skills/feedback`), which has its own contract
- change a file, or reach the network → nobody, by decision: a check only reads

## 3. Depends on

Windows PowerShell 5.1, git. Nothing else.

## 4. The copies check

When a project copies a piece of the method and one side changes later, the two drift apart: this check tells the project which copies differ, so a port is done or a rule learned there is brought back here. It lives here because the master copies do. The clauses: what is compared (C-4.1), what it prints (C-4.2, C-4.4), a machine without this repository (C-4.3), the pages read and never copied (C-4.5).

- **C-4.1** Each master piece is compared with the project's copy, line endings ignored; for the table only its comment lines at column 0 count (the head above the rows and the explanation under them), the rows being the project's.
- **C-4.2** Each pair gets one row: `same`, `differs (+N -M lines)`, `missing here` or `missing in the method`; asked for a summary, one line of counts; it never turns the gate red.
- **C-4.3** On a machine without this repository, it prints one line saying so and never turns the gate red.
- **C-4.4** It prints the method's revision (the `revision:` line of `README.md`, `r?` when missing) above its rows and in its summary, so a project's gate says which standard it was compared with.
- **C-4.5** The two process pages of `practices/`, how a screen is reviewed on a canvas (`practices/design_review.md`) and how feedback is taken in an app (`practices/feedback.md`), are read by a project, never copied, and the copies check names neither.

## 5. This repository's gate

We want one command that says this repository is green, quick enough to be run as often as it should be, and a record the project page reads, the method's half standing apart from a tool's. The clauses: the one command (C-5.1), its record (C-5.2), the checks of what changed (C-5.3), every script read as written (C-5.4), a tool's checks listed in its half (C-5.5), nothing of the method's half needing a tool's (C-5.6), nor naming one (C-5.7), several checks at once (C-5.8).

- **C-5.1** The gate is one command. Asked nothing else, it runs every check this repository has. Every check runs to its end, a red one never stopping the others; the gate is red when one check is, its last lines name each red check, and its very last line says green or red.
- **C-5.2** Each run writes `target/gate.json`, small on purpose, the project page drawing its gate from it: `state` (green or red), `at` (when), `seconds` (how long), `whole` (every check ran, or only those of what changed), `steps` (each check's name, its state, green, red or skipped, and its seconds, in the list's order) and `tests` (how many cases each suite ran).
- **C-5.3** Asked for the checks of what changed, the gate runs only the checks that read a file changed since the branch left the main one, committed or not, and skips the others. Each check names what it reads; a check that names nothing is always run; a change to the gate's own scripts, or to a file no check names, runs them all. Its very last line says the run was not whole, with how many checks ran of how many.
- **C-5.4** Every script of this repository is one Windows PowerShell 5.1 reads as written, and it opens on its help block. A script that is not is named with its line, and the gate is red.
- **C-5.5** The checks of a tool's half are listed in that half and run after the method's own; without that half, the gate runs the method's checks alone.
- **C-5.6** Nothing in the method's half needs a file of a tool's half: the gate is red on a script or a page there that loads or runs one, the gate's own list of the tool's checks and the page's token counter left out.
- **C-5.7** The method's half names no tool: the gate is red on a file there that names one, a line that only points a reader at a tool's half left out.
- **C-5.8** The checks run several at once. Two checks that write the same folder never run together, and the result is the one a run one after another gives: the same verdicts, the same counts, the record in the list's order whatever finished first. A check's lines are printed together, never mixed with another's.

## 6. The pages stay true

The owner reviews the pages, never the code, so a page that says something false makes the review false. The gate reads every page and turns red on the ways a page usually goes false: a number nobody updates (C-6.1), a file that moved (C-6.2), a promise with no check behind it (C-6.3), a check that cites a step nobody can walk (C-6.4).

- **C-6.1** A page states no literal count of what a script prints or the page lists: a number before `cases`, `checks`, `steps`, `tests`, `calls`, `kinds`, `layers` (in digits or in words) or `files` (in digits) is red, named with its file and line. Left alone: a count whose things are named right after it, a coverage table's count of a kind (the count, a middle dot, the kind), a run log row, the review line, a `// ` thread, a fenced code block.
- **C-6.2** Every file a page names is there. A path written as code is looked for from the page's folder, its project's root or the repository's root; a missing one is red, named. Left alone: a placeholder, a pattern, a folder of a machine, what is made at run time (`target/`).
- **C-6.3** Every clause of a contract has one row in the table of the validation beside it. A clause with no row, a clause with two, a row naming a clause the contract lacks, or a contract with no validation beside it is red, named. For a part cut in pages, each page under `specifications/` is held as a part's contract is, against the validation beside it. A page whose sections leave its ten, a step outside the matching hundred, two pages sharing a ten, or a page missing one of its three pages is red, named.
- **C-6.4** Every by-hand step a row cites is a step of that validation's walk, or of the validation the row names. A step cited that is not there, written twice or already ticked is red, named. In a part cut in pages a step's number says where it is looked for: under 100 in the frame's walk, in a hundred in that subject's.

## 7. The comment rule

We want comments short enough to be read. A project's gate runs this check on its code; it lives here because its master copy does, like every check a project copies. The clauses: what counts as too long (C-7.1), when it is red (C-7.2).

- **C-7.1** In the swept code files (under every part of the table and the project's listed paths: Rust, C and C++, JavaScript and TypeScript, Vue, Python), a comment block longer than six lines, or a file's first block longer than ten, is one line naming the file, the line and the length; a section banner and fenced code in a doc comment do not count.
- **C-7.2** With a long comment, or no file found to check, it turns the gate red; otherwise it prints one green line.

## 8. The review line

We want every important page to say who wrote it and whether the owner has read it, in one line a script can read, and the owner's notes on it answered in the file itself, so any reader, or a plain editor, shows the same thing. The clauses: the line and who writes it (C-8.1, C-8.2), a page a script makes (C-8.3), the owner's notes (C-8.4, C-8.6), no history in a page (C-8.5).

- **C-8.1** Every page the owner reviews carries, under its title, the line `> written by <who> <date> · reviewed by the owner: <date>[, <mark>]`, with `not yet` in place of the date until the owner has read it. The date alone says the owner read the page; `ok` or `to rework` after it is the owner's word on it.
- **C-8.2** The date and the mark are the owner's alone. The owner writes them by hand, marks the page in a reader, or tells the agent; in the last two the agent copies the mark into the file. A `// read` the owner leaves as the page's last line counts the same. By itself an agent never dates a page: it writes only `not yet`.
- **C-8.3** A page a script rebuilds, not written to be reviewed, carries `> generated by …` in place of the review line, and the review report leaves it out.
- **C-8.4** A note of the owner's is a line starting with `// ` in the page; an agent's answer is a `// agent: ` line right under it, or a line under the name the project's road file gives its agent (`// <that name>: `), the two one thread. A line under any other name is a note of the person named, never an answer. The owner's go on an answer is `// ok` under it, or an Ok on it in a reader. An agent never removes a note by itself. A thread leaves the page when the owner removes it, when the agent has done what it proposed after the owner's go, or when the owner asks the agent to clean the page.
- **C-8.5** A page ships without its history: it says what is true today, never how it came to be. The gate reads every page and turns red on a pass number, a revision number standing for a change, a date, or words quoted as the owner's, and it names the file, the line and the word it found. Left alone: the review line (its writer and date, the owner's date and mark, nothing more), the method's `revision:` line, a validation's run log, a code block.
- **C-8.6** The owner's notes left in a page never turn the gate red. The gate counts them and names each one, so the owner sees which pages still carry a thread and closes it.

## 9. The review report

We want to see at a glance which pages the owner has read since they last changed, without the gate ever failing on it, whatever the stack of the project. The clauses: the pages it covers (C-9.1), what a row says and the summary (C-9.2, C-9.3), when a page counts as changed or answered (C-9.4, C-9.5), what changed in a contract (C-9.6), the one judge (C-9.7).

- **C-9.1** The report covers the README, CONTRACT and VALIDATION of every part of the table (each row's path in `status.yaml`; listed even without a review line, as `no line`), `docs/*.md`, plus every other tracked markdown file that carries the review line of C-8.1.
- **C-9.2** Each file gets one row: its path, then its state, `reviewed <date>`, `changed since <date>`, `answered`, `never reviewed` or `no line`, then the owner's mark: `read`, `ok`, `to rework`, or `-` when there is none or the word after the date is no mark. These marks are a part's review state; the table carries none.
- **C-9.3** Asked for a summary (the gate asks so), it prints one line in place of the rows, the counts of each state: `reviews: <n> file(s): <n> reviewed, <n> changed since, <n> never reviewed, <n> no line, <n> unknown mark`, the last figure the rows whose word after the date is no mark; whatever it finds, it never turns the gate red.
- **C-9.4** A page is `changed` only when its text differs from what it was at the hour of the owner's mark. The review line, the owner's notes, blank lines and trailing spaces do not count, so a mark committed later changes nothing. The hour comes from the record a reader keeps of the owner's marks (`target/reading.json`); without one, it is the end of that day.
- **C-9.5** A page is `answered` when the agent answered a note of the owner's in it and the owner has not written `// ok` under the answer; it is said so whatever else its state.
- **C-9.6** For a contract that changed, the report says which: a clause (a numbered promise) added, removed or reworded, or only the wording around the clauses.
- **C-9.7** This report is the one judge of what waits for the owner's read. Asked for it as data, it writes one entry a file: its state, the owner's mark, the hour compared with, what changed. The project page and any reader show that, and judge no page themselves; the readers that cannot run the check follow the same cases, kept beside it.

## 10. Behaviour

| Situation | Reaction |
|---|---|
| this repository in another folder than the one the checks expect | a setting of the machine names it |
| a check run outside a git checkout | it falls back to the folder above its own |
| a review line lower than a page's first eight lines | it is not seen: the page reads as having no line |
| a history word that is the thing itself ("a force push", the text of a feedback note) | the pattern is narrowed, never a file left out |
| a count that is a real promise ("a comment block longer than six lines") | it stays: it is no count of what a script prints; a list's count is named in the page, or the page points at the script |

## 11. Wanted, not promised yet

- the copies check in this repository's gate, against the projects' copies
- decided at the stabilisation: whether the canvas review and the in-app feedback stay in the method or move to the projects that use them
- a coverage table's counts by kind checked against the counts its script prints
