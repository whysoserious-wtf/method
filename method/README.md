# method — the way of working every project follows

> written by the agent 2026-10-20 · reviewed by the owner: not yet

revision: r5 · 2026-11-23

// "the way of working every project follows" : le problème, c'est que c'est mes projets à moi, donc à voir comment on reformule ça.
// agent: true of yours only. Proposed title: "the way of working", and nothing that says whose projects.

## What the method is

A handful of rules that let you and the agents work on the same repository without you reading the code. Everything in this folder is that way of working, the same for every project and every owner.
// "without you reading the code" : trouver une meilleure formulation, en mode "avec ça on fait du code tellement propre qu'il n'y a pas forcément besoin d'aller plus loin".
// agent: proposed: "what the software promises is written and each promise is checked, so you can trust it without opening the code."

- **The table** (`status.yaml`): one row per part, its stage, what an agent may do there, what came last and what comes next. A part is a row with its `path` and its three documents, whatever the stack (Rust, C, Python, Qt, a folder of scripts). You read it first; it tells you where things stand.
- **The three documents of a part**: `README.md` says how it works, `CONTRACT.md` what it promises, `VALIDATION.md` how you check each promise yourself. You review these, never the code.
- **The review line and its marks**: the line under every title says who wrote the page and when you last read it, with your word (ok, to rework). Your marks on a part's three documents are its review state: nothing else records it. A page changed since your read is one whose text changed since the hour of your mark; a page that answers a note of yours waits for you too. One script judges that, `checks/check_reviews.ps1`, and every reader shows what it says.
- **Your notes and the answers**: a `// ` line of yours in a document is a note; the agent answers right under it with a `// agent: ` line, the two one thread; `// ok` under the answer is your go.
// "A page changed since your read is one whose text changed since the hour of your mark" : c'est pas ouf. Et il y a peut-être trop de choses dans the review line and its marks, c'est un peu long. À savoir si ça doit être là, sachant que le début répète ce qu'on a dit dans le README d'avant. Ça fait un ensemble avec your notes. Et ça fait partie de la méthode ou pas ? Ça fait très écrit par rapport à moi, ce que j'ai fait : l'idée, ce serait de rendre ça plus commun.
// agent: agreed. One bullet for both: "the reader's read is written on the page, and their notes under the text". Part of the method, yes; the detail stays in review_line.md, said for any reader.
- **The gate** (`gate/verify.ps1`): one script that runs every check. Green means the agents' work holds; nothing merges red.
- **The hooks** (`hooks/`): small scripts that stop an agent before a chained command, a locked file or a risky call. You get a prompt only where your yes matters.
// "You get a prompt only where your yes matters" : c'est bizarrement dit.
// agent: reworded: "the agent is stopped before a risky call, and you are asked only when the decision is yours." The guards themselves go to the tool's side.

These conventions live in the files only: any editor shows them, and a reader is a convenience over them. What a reader shows and how is its own contract, not the method's.
// Les conventions dont tu parles, c'est les double slash et la review line ?
// agent: yes, those two. The sentence only says they are plain text, readable with no tool. It stays, shorter, right after them.

The example to look at: this repository's own `status.yaml` (the table) and `road.yaml` (what is being worked on, in order), at its root.
// J'ai pas de road.yaml, je pense. J'ai un status.yaml dans la méthode, mais pas de road.
// agent: you are right: no road.yaml here. The page names a file that is not there, and the gate did not see it. Gone in the rewrite; the check is to mend.

Not the method: the lists (`lists/`) are your own rules, what runs, what asks and what is refused on your machines. The hooks apply your lists, which is why the two read as one thing.

## The folder

The pages a person reads sit at the root of the folder; the scripts sit in `checks/`, `gate/` and `hooks/`.

```
method/
├── README.md            this page
├── CONTRACT.md          what the method's checks promise (this repository's own)
├── VALIDATION.md        how you check those promises, step by step (this repository's own)
├── contract_spec.md     how a part's README, CONTRACT and VALIDATION are written: the rules, three templates
├── coding_conventions.md  the rules this repository's own scripts follow, and who holds each
├── review_line.md       the line under every title: who wrote it, when you read it, your mark
├── status_header.yaml   the head of the table and, under its rows, what each column means
├── design_review.md     how a screen or a page is designed with you on a canvas before it is built
├── feedback.md          the feedback key every app carries: a screenshot and your note
├── checks/
│   ├── check_reviews.ps1      the review report, the one judge: one row per document, its state, your mark; -Json for its data
│   ├── test_reviews.ps1       its cases, run by the gate
│   ├── review_cases.json      the same cases as data, for a reader that cannot run the script
│   ├── check_comments.ps1     the short-comment rule on the code
│   └── check_method.ps1       compares a project's copies with this folder, prints the revision
├── gate/                this repository's gate, shipped with the kit as the kit's own (a project has its own, `scripts/verify.ps1`)
│   ├── verify.ps1       every check in one command
│   ├── check_history.ps1 · test_history.ps1   a shipped page carries no history, and its cases
│   ├── check_pages.ps1 · test_pages.ps1       a page stays true: no literal count, every path there, every clause covered
│   ├── check_scripts.ps1 · test_scripts.ps1   every script read as Windows PowerShell 5.1 reads it, on its help block, and its cases
│   ├── pages_lib.ps1    what the page checks, the gate and the stranger's check share: the files, the paths
│   └── check_colours.ps1  no colour outside the stylesheet's tokens
└── hooks/               the three hooks: one command per call, the edit guard, the asks log
    ├── one_command.ps1 · guard_edits.ps1 · asks.ps1
    ├── repo_root.ps1 · data_folders.ps1   the repository found from a hook's folder; the data folders the lists name
    ├── grant.ps1        the kinds a pass announced, granted up front on your yes
    ├── test_hooks.ps1   their cases
    └── README.md · CONTRACT.md · VALIDATION.md   how they work, their promises and walk
```
// Le status_header.yaml, équivalent status.yaml, c'est quoi ? C'est juste un follow-up ou quoi ? Comment ça se passe ?
// agent: it is the top of a project's table: the lines that explain its columns, copied over a project's own status.yaml, its rows kept. Badly named; it folds into the example project's table.

## In a project

Each part of a project has its own `README.md`, `CONTRACT.md` and `VALIDATION.md`: that is the point of the method. The `CONTRACT.md` and `VALIDATION.md` of this folder are the method's own, for its checks; a project writes its parts' three by `contract_spec.md`.

| Piece | Where a project puts it |
|---|---|
| `contract_spec.md` | copied as `docs/contract_spec.md` |
| `status_header.yaml` | the comment lines of its `status.yaml`, its rows untouched |
| `review_line.md` | stated in its dev guide |
| the scripts of `checks/` | copied to `scripts/`; its own swept paths in `scripts/comment_paths.txt` |
| the feedback reader, `read_feedback.ps1` in the `/feedback` skill's `scripts/` (`.claude/skills/feedback/scripts/`, beside the skill that runs it) | copied to `scripts/` |
| `hooks/guard_edits.ps1` | copied to `scripts/hooks/`, wired in `.claude/settings.json` before an edit and after it (your yes kept for the session); the other two hooks are user-level, put in place by `install/` |
| `gate/verify.ps1` | none: each project has its own gate, which runs the review report and the copies check |
| `design_review.md`, `feedback.md` | read, never copied |

// "review_line.md, stated in its dev guide" : je comprends pas ce que ça veut dire.
// agent: it meant: a project says in its own guide that its pages carry the line. Badly said. It becomes: "used as it is, nothing to copy".
// Le reader feedback, est-ce qu'il doit faire partie de la méthode ?
// agent: no. It reads the notes of an app's feedback key, a habit of your stack. It leaves the method with the two pages below.
// Design review et feedback.md, pourquoi ils sont "read, never copied" ?
// agent: they describe two habits of yours (a screen designed on a canvas, a feedback key in every app), with no check behind them. Not the method: they go with your own conventions.
// Et la gate, est-ce qu'il faut la construire ? Est-ce qu'il faut que le user la construise ? Comment on fait ça ?
// agent: nobody builds one from nothing: the example project ships a gate to copy, and the method's checks plug into it. The page must say so in one line, where it says "none" today.

A piece is copied whole (`Copy-Item`), never edited in place. The copies check says, for each, `same`, `differs`, `missing here` or `missing in the method`: a `differs` is a port waiting, or a rule to bring here. A rule learned in a project is written here first, then ported. `LORISSE_REPO` names this repository when it is not at `C:\software\lorisse`.
// Après le tableau, on commence à parler de Lorisse. Pourquoi est-ce qu'on parle de Lorisse ici ? C'est chelou.
// agent: a leftover of my own setup: a setting's name and a folder of your machine. No place in the method; gone in the rewrite, and the setting renamed with the cut.

**A pass.** A builder works in its own worktree on its branch `agent/<name>`, one part at a time, and makes one commit when its checks are green; it never touches `main` and never pushes. Its brief ends with the order of its report. The launch and the report carry the same six fields in the same order, the launch as the estimate and the report as the measure, so two passes compare at a glance: minutes · tokens · dollars · the asks it may raise · the checks expected (name and count) · the version.
// Pourquoi est-ce qu'on parle de la passe là ? Est-ce que c'est le bon endroit ?
// agent: no. A pass is one of the method's four pieces and belongs in "What the method is", in two lines; the worktree and the six fields are the tool's side.

**A page for any setup.** A page the kit ships (the three documents of every part among them) is written for the owner of any setup: present tense, the thing as it stands. It carries no pass number, no revision number in place of a rule, no date outside the review line and a VALIDATION's run log, no quotation of the owner, no story of how it came to be: that is git's. The run log of a VALIDATION page is the one place a date and a story belong, one row per run. The gate's history step (`gate/check_history.ps1`) holds every shipped page to it, its review line included; your `// ` threads still in a shipped page are counted apart, never red, for you to close.
// "A page for any setup", je comprends absolument pas ce qui se passe.
// agent: it says: a page of the method tells the thing as it stands, with no date, no history, no quote of you. A rule for whoever writes these pages: it moves to the contract spec.

## The revisions

The method is numbered so a project knows which standard its parts were written on: the revisions move fast, and a project's parts follow at its own stabilisation. A revision is a stable state you name after your review; until then changes go under the current number. A project's row may carry `method: r<n>`, the revision the part was last aligned to. How each came to be is in git.
// "the revisions move fast" : ça, on va pas le laisser, il faut pas faire peur aux gens. Et l'intro des révisions, c'est assez chelou, comment c'est dit. Faut juste qu'on explique comment les révisions fonctionnent.
// agent: agreed. Three sentences: a revision is a stable state, named by its author; a project notes which one a part follows; nothing forces a project to move. "Move fast" goes.

- **r1 — the tree.** A part is a folder with README · CONTRACT · VALIDATION on top; the table, the gate, the hooks, the review line; by hand is a short walk, not a list.
- **r2 — your read on the line.** Your read dated on the review line where you read; the table reads its rows first, with `what` and `last`; the coverage by kind of check; the canvas review and the in-app feedback; the feedback reader and `/feedback`.
- **r3 — your marks, and steps you can walk.** After your date, a word: ok, to rework; every by-hand step reads Do · See · Proves; pages human-mind-sized.
- **r4 — your marks are a part's review state.** The table carries no review column; your mark on each document is the record, and `to rework` with your notes is what the agent acts on.
- **r5 — a walk on a sample, a contract of single promises.** A validation opens on where its last run stands; each step is numbered moves, every move with what you see; a walk runs on a sample made for it, the same any day, and tests its part alone; the table for the gate comes last. A clause is one promise in one or two sentences, and a contract too long to read is a part to split.
