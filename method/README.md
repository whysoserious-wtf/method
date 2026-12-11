# method — the way of working

> written by Lorisse 2026-10-20 · reviewed by the owner: 2026-12-05, ok

revision: r6 · 2026-12-10

This folder holds the method itself: its rules, written as pages, and the checks that hold a project to them. What the method is, in four things, is on the repository's first page (`README.md`, at the root). This page says what is in the folder, and what a project takes from it.

## The rules

- **`contract_spec.md`**: how the three pages of a part are written, with a template for each. It is the method on one page.
- **`review_line.md`**: how an owner and an agent talk inside a page. Under every title, one line says who wrote the page and when the owner last read it, with his word: read, ok or to rework. Under any paragraph, a line starting with `// ` is a note of the owner's, and the agent answers right under it. All of it is plain text, so any editor shows it.
- **`status_header.yaml`**: the top of a table: the lines that say what each column means.

## What the agent may do

It is not left to the agent. The table says it for each part: work freely, ask first, or not touch. The owner's own lists (`claude-code/lists/`) say it for each command: runs alone, asks, or is refused. Guards enforce both: the agent is stopped before a risky call, and the owner is asked only when the decision is theirs. The guards (`claude-code/hooks/`) are written for one tool today, Claude Code; another tool would need its own.

## The folder

The pages an owner reads sit at the root of the folder; the scripts sit in `checks/` and `gate/`.

```
method/
├── checks/
│   ├── check_comments.ps1     the short-comment rule on the code
│   ├── check_method.ps1       compares a project's copies with this folder, prints the revision
│   ├── check_reviews.ps1      the review report, the one judge: one row per page, its state, the owner's word; -Json for its data
│   ├── review_cases.json      the same cases as data, for a reader that cannot run the script
│   └── test_reviews.ps1       its cases, run by the gate
├── gate/                this repository's own gate; a project gets its own from start/new-project.ps1
│   ├── check_colours.ps1  no colour outside the stylesheet's tokens
│   ├── check_halves.ps1   nothing of the method's half needs a file of a tool's half, no file there names a tool, and its cases
│   ├── check_history.ps1 · test_history.ps1   a page carries no history, and its cases
│   ├── check_pages.ps1 · test_pages.ps1       a page stays true: no literal count, every path there, every clause covered
│   ├── check_scripts.ps1 · test_scripts.ps1   every script read as Windows PowerShell 5.1 reads it, on its help block, and its cases
│   ├── pages_lib.ps1    what the page checks share: the tracked files, the paths
│   ├── test_gate.ps1    the gate's own cases, over made-up lists of tiny steps
│   └── verify.ps1       every check in one command, several at once; -Changed for the checks of what changed
├── contract_spec.md     how a part's README, CONTRACT and VALIDATION are written: the rules, three templates
├── CONTRACT.md          what the method's checks promise
├── README.md            this page
├── review_line.md       the line under every title, and the notes under the text
├── status_header.yaml   the top of a table: the lines that say what each column means
└── VALIDATION.md        how those promises are checked, step by step
```

The guards, for Claude Code (one command per call, the edit guard, the asks log), sit in `claude-code/hooks/`, with their own three pages; the two process pages, how a screen is reviewed on a canvas and the feedback key an app carries, sit in `practices/`.

This folder is a part like any other, so it has its own three pages: its `CONTRACT.md` and `VALIDATION.md` are about the method's checks. They are not models to copy: a project writes the three pages of its parts from `contract_spec.md`.

## What a project takes from this folder

A project that follows the method does not point at this folder: it carries its own copy of each piece it uses, and `start/new-project.ps1` puts each in place. So it keeps working when this repository changes, and a check says when a copy has fallen behind.

| Piece | What a project does with it |
|---|---|
| `contract_spec.md` | copies it as `docs/contract_spec.md` |
| `status_header.yaml` | puts its lines at the top of its own `status.yaml`; the rows are the project's |
| `review_line.md` | copies it as `docs/review_line.md` |
| the scripts of `checks/` | copies them to `scripts/`; its own swept paths go in `scripts/comment_paths.txt` |
| `gate/verify.ps1` | does not copy it: a project gets its own gate from `start/new-project.ps1` (`start/project/verify.ps1`), which runs the review report and the copies check, and adds its own checks |
| `practices/design_review.md`, `practices/feedback.md` | reads them: nothing to copy |

The project's reading order for its agent, whatever the agent, is `AGENTS.md` at its root, written by `start/new-project.ps1`. What Claude Code adds, by its own step (`claude-code/install/add-to-project.ps1`):

- `CLAUDE.md`, pointing at `AGENTS.md`;
- the edit guard, `claude-code/hooks/guard_edits.ps1`, copied to `scripts/hooks/` and wired in `.claude/settings.json` before an edit and after it; the other two guards are set for the whole machine by `claude-code/install/`;
- the feedback reader of the `/feedback` skill, copied to `scripts/`;
- the worktrees' folder, ignored by git.

A piece is copied whole, never edited in place. The copies check says, for each, `same`, `differs`, `missing here` or `missing in the method`: a `differs` is a port waiting, or a rule to bring here. A rule learned in a project is written here first, then ported.

**Writing a page of the method.** A page says the thing as it stands, in the present tense, for any reader: no date outside the review line and a validation's run log, no story of how it came to be, no quotation. That is git's. The gate holds every page to it (`gate/check_history.ps1`); an owner's `// ` notes still in a page are counted apart, never red.

## The revisions

The method is numbered. A revision is a stable state of these rules, named by its author once reviewed. A project may note, on a part's row, the revision that part follows (`method: r<n>`); nothing obliges a project to move to the next one. What each brought:

- **r1**: the base. A part is a folder with its three pages; the table, the gate, the guards, the review line.
- **r2**: the read is dated on the page; the table says what each part is and what came last.
- **r3**: a word after the date, ok or to rework; every step done by hand says what to do, what to see and what it proves.
- **r4**: the words on a part's three pages are its review state: the table carries no review column.
- **r5**: a validation is a short walk on a sample made for it, the same any day; a contract's clause is one promise, in a sentence or two.
- **r6**: the method stands alone and names no tool, what one tool needs kept apart; a part's stage is `design`, `test` or `validated`, and a lock is a right; a contract says who acts, and what nobody does and why.
