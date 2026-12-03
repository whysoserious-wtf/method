# method — the way of working

> written by Lorisse 2026-10-20 · reviewed by the owner: 2026-12-03

revision: r5 · 2026-11-23

This folder holds the method itself: its rules, written as pages, and the checks that hold a project to them. What the method is, in four things, is on the repository's first page (`README.md`, at the root). This page says what is in the folder, and what a project takes from it.
// Je me demande si ça redit pas un peu trop la même chose que le document d'avant.
// agent: it did. The opening now points to the first page and no longer says the four things again; this page keeps what only it says.

## The rules

- **`contract_spec.md`**: how the three pages of a part are written, with a template for each. It is the method on one page.
- **`review_line.md`**: how an owner and an agent talk inside a page. Under every title, one line says who wrote the page and when the owner last read it, with his word: read, ok or to rework. Under any paragraph, a line starting with `// ` is a note of the owner's, and the agent answers right under it. All of it is plain text, so any editor shows it.
- **`status_header.yaml`**: the top of a table: the lines that say what each column means.
// "The read, written on the page", j'aime pas trop la façon de le dire.
// agent: gone: the bullet is named by its page and says what it is, how an owner and an agent talk inside a page.

## What the agent may do

It is not left to the agent. The table says it for each part: work freely, ask first, or not touch. The owner's own lists (`lists/`) say it for each command: runs alone, asks, or is refused. Guards enforce both: the agent is stopped before a risky call, and the owner is asked only when the decision is theirs. The guards of this folder (`hooks/`) are written for one tool today, Claude Code; another tool would need its own.

## The folder

The pages an owner reads sit at the root of the folder; the scripts sit in `checks/`, `gate/` and `hooks/`.

```
method/
├── README.md            this page
├── CONTRACT.md          what the method's checks promise
├── VALIDATION.md        how those promises are checked, step by step
├── contract_spec.md     how a part's README, CONTRACT and VALIDATION are written: the rules, three templates
├── coding_conventions.md  the rules this repository's own scripts follow, and who holds each
├── review_line.md       the line under every title, and the notes under the text
├── status_header.yaml   the top of a table: the lines that say what each column means
├── design_review.md     how a screen or a page is designed on a canvas before it is built
├── feedback.md          the feedback key an app carries: a screenshot and a note
├── checks/
│   ├── check_reviews.ps1      the review report, the one judge: one row per page, its state, the owner's word; -Json for its data
│   ├── test_reviews.ps1       its cases, run by the gate
│   ├── review_cases.json      the same cases as data, for a reader that cannot run the script
│   ├── check_comments.ps1     the short-comment rule on the code
│   └── check_method.ps1       compares a project's copies with this folder, prints the revision
├── gate/                this repository's own gate; a project has its own, started from the example project's
│   ├── verify.ps1       every check in one command
│   ├── check_history.ps1 · test_history.ps1   a page carries no history, and its cases
│   ├── check_pages.ps1 · test_pages.ps1       a page stays true: no literal count, every path there, every clause covered
│   ├── check_scripts.ps1 · test_scripts.ps1   every script read as Windows PowerShell 5.1 reads it, on its help block, and its cases
│   ├── pages_lib.ps1    what the page checks and the gate share: the files, the paths
│   └── check_colours.ps1  no colour outside the stylesheet's tokens
└── hooks/               the guards, for Claude Code: one command per call, the edit guard, the asks log
    ├── one_command.ps1 · guard_edits.ps1 · asks.ps1
    ├── repo_root.ps1 · data_folders.ps1   the repository found from a guard's folder; the data folders the lists name
    ├── grant.ps1        the kinds a pass announced, granted up front on the owner's yes
    ├── test_hooks.ps1   their cases
    └── README.md · CONTRACT.md · VALIDATION.md   how they work, their promises and walk
```

This folder is a part like any other, so it has its own three pages: its `CONTRACT.md` and `VALIDATION.md` are about the method's checks. They are not models to copy: a project writes the three pages of its parts from `contract_spec.md`.

## What a project takes from this folder

A project that follows the method does not point at this folder: it carries its own copy of each piece it uses. So it keeps working when this repository changes, and a check says when a copy has fallen behind.

| Piece | What a project does with it |
|---|---|
| `contract_spec.md` | copies it as `docs/contract_spec.md` |
| `status_header.yaml` | puts its lines at the top of its own `status.yaml`; the rows are the project's |
| `review_line.md` | uses it as it is: nothing to copy |
| the scripts of `checks/` | copies them to `scripts/`; its own swept paths go in `scripts/comment_paths.txt` |
| the feedback reader, `read_feedback.ps1` (in the `/feedback` skill's `scripts/`, under `.claude/skills/feedback/scripts/`) | copies it to `scripts/` |
| `hooks/guard_edits.ps1` | copies it to `scripts/hooks/` and wires it in `.claude/settings.json`, before an edit and after it; the other two guards are set for the whole machine by `install/` |
| `gate/verify.ps1` | does not copy it: a project starts from the example project's gate (`kit/example-project/scripts/verify.ps1`), which runs the review report and the copies check, and adds its own checks |
| `design_review.md`, `feedback.md` | reads them: nothing to copy |

A piece is copied whole, never edited in place. The copies check says, for each, `same`, `differs`, `missing here` or `missing in the method`: a `differs` is a port waiting, or a rule to bring here. A rule learned in a project is written here first, then ported.
// In a project : pourquoi on parle des 3 pages, mais contract et validation... Bizarre. Il faudra expliquer un peu pourquoi on parle de "what a project does with it".
// agent: done: the section says first why a project copies (it keeps working when this changes, and a check says when it is behind); and the odd sentence on this folder's own contract moved under the tree, said plainly.

**Writing a page of the method.** A page says the thing as it stands, in the present tense, for any reader: no date outside the review line and a validation's run log, no story of how it came to be, no quotation. That is git's. The gate holds every page to it (`gate/check_history.ps1`); an owner's `// ` notes still in a page are counted apart, never red.

## The revisions

The method is numbered. A revision is a stable state of these rules, named by its author once reviewed. A project may note, on a part's row, the revision that part follows (`method: r<n>`); nothing obliges a project to move to the next one. What each brought:

- **r1**: the base. A part is a folder with its three pages; the table, the gate, the guards, the review line.
- **r2**: the read is dated on the page; the table says what each part is and what came last.
- **r3**: a word after the date, ok or to rework; every step done by hand says what to do, what to see and what it proves.
- **r4**: the words on a part's three pages are its review state: the table carries no review column.
- **r5**: a validation is a short walk on a sample made for it, the same any day; a contract's clause is one promise, in a sentence or two.
