# method — the way of working

> written by Lorisse 2026-10-20 · reviewed by the owner: 2026-12-03, to rework

revision: r5 · 2026-11-23

// "the way of working every project follows" : le problème, c'est que c'est mes projets à moi, donc à voir comment on reformule ça.
// agent: done: "the way of working", and nothing in the page says whose projects.

## What the method is

A handful of rules for an owner and an agent who build software together. What each part promises is written, and each promise is checked: so the owner can trust the software without opening the code. Everything in this folder is that way of working.
// Pourquoi "nothing in it belongs to one project or one person" dans le What the method is ?
// agent: no good reason: it was my answer to your note on the title, left in the text. Gone.
// "without you reading the code" : trouver une meilleure formulation, en mode "avec ça on fait du code tellement propre qu'il n'y a pas forcément besoin d'aller plus loin".
// agent: done, in the second sentence above. Say if it should be bolder.

- **The table** (`status.yaml`): one row per part, with its stage, what the agent may do there, what came last and what comes next. A part is a folder with its three pages, whatever the language. It is the page to read first: it says where things stand.
- **The three pages of a part**: `README.md` says how it works, `CONTRACT.md` what it promises, `VALIDATION.md` how each promise is checked. The owner reads these three, not the code.
- **The read, written on the page**: the line under every title says who wrote the page and when it was last read, with one word: read, ok or to rework. A note is a `// ` line under the text it is about, and the agent answers right under it. Both are plain text, so any editor shows them. `review_line.md` says the whole of it.
- **The gate**: one command that runs every check and ends on green or red. Nothing is merged red.
- **A pass**: the unit of work: a brief that fits on one page, one part built, a report in a fixed order.
// "A page changed since your read is one whose text changed since the hour of your mark" : c'est pas ouf. Et il y a peut-être trop de choses dans the review line and its marks, c'est un peu long. À savoir si ça doit être là, sachant que le début répète ce qu'on a dit dans le README d'avant. Ça fait un ensemble avec your notes. Et ça fait partie de la méthode ou pas ? Ça fait très écrit par rapport à moi, ce que j'ai fait : l'idée, ce serait de rendre ça plus commun.
// agent: done: one bullet for the line and the notes, said for any reader; the detail is left to review_line.md.
// Je sais plus où on parle des notes : on met juste ok et to rework, mais il y a read aussi.
// agent: done: the three words are named, read, ok and to rework.
// Les conventions dont tu parles, c'est les double slash et la review line ?
// agent: yes, those two. The sentence that said so is now half a line in their bullet: "plain text, so any editor shows them".
// Pourquoi est-ce qu'on parle de la passe là ? Est-ce que c'est le bon endroit ?
// agent: done: a pass is the last bullet above, in one line; its paragraph further down is gone (the worktree and the six fields are in the agent's own pages).
// Pour the table, "it is read first" : it is to read first.
// agent: done: "It is the page to read first".
// Là, le truc des review lines, etc. : qu'est-ce qu'on en fait ?
// agent: my view: it stays in the method, as this one bullet. It is how the owner's read is recorded, and "the owner reads the three pages" needs that. Its detail keeps its own page. Your call.
// Je pense que le fait de pouvoir parler avec un agent à l'intérieur, c'est une bonne chose : la méthode, elle est avec un agent, et ça permet de communiquer avec lui. Après, il faut voir ce qu'on garde dans la méthode, est-ce qu'il y a du reader, etc.
// agent: settled then: the line and the notes are the method's, as the way an owner and an agent talk on a page. A reader that shows them is a tool, outside the method.

What the agent may do is not left to the agent. The table says it for each part: work freely, ask first, or not touch. The owner's own lists (`lists/`) say it for each command: runs alone, asks, or is refused. Guards enforce both: the agent is stopped before a risky call, and the owner is asked only when the decision is theirs. The guards of this folder (`hooks/`) are written for one tool today, Claude Code; another tool would need its own.
// "You get a prompt only where your yes matters" : c'est bizarrement dit.
// agent: done, in the sentence above; and the page now says the guards are one tool's.
// Je comprends pas la phrase "The agent's rights are written, in the table and in each person's own lists". Donc bon, owner. Et c'est écrit pour un tool, mais ça pourrait être amélioré plus tard.
// agent: rewritten above in four short sentences, with "owner" everywhere on the page, and "one tool today; another tool would need its own".

The example to look at: this repository's own `status.yaml`, at its root, and the small project under `kit/example-project/`.
// J'ai pas de road.yaml, je pense. J'ai un status.yaml dans la méthode, mais pas de road.
// agent: done: the file that is not there is no longer named. The gate's check that should have seen it is still to mend.

## The folder

The pages a person reads sit at the root of the folder; the scripts sit in `checks/`, `gate/` and `hooks/`.

```
method/
├── README.md            this page
├── CONTRACT.md          what the method's checks promise (this repository's own)
├── VALIDATION.md        how those promises are checked, step by step (this repository's own)
├── contract_spec.md     how a part's README, CONTRACT and VALIDATION are written: the rules, three templates
├── coding_conventions.md  the rules this repository's own scripts follow, and who holds each
├── review_line.md       the line under every title: who wrote it, when it was read, the reader's word
├── status_header.yaml   the top of a table: the lines that say what each column means
├── design_review.md     how a screen or a page is designed on a canvas before it is built
├── feedback.md          the feedback key an app carries: a screenshot and a note
├── checks/
│   ├── check_reviews.ps1      the review report, the one judge: one row per page, its state, the reader's word; -Json for its data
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
// Le status_header.yaml, équivalent status.yaml, c'est quoi ? C'est juste un follow-up ou quoi ? Comment ça se passe ?
// agent: its line in the tree now says what it is: the top of a table, the lines that explain the columns. Its name and its place change with the cut (into the example project's table).

## In a project

Each part of a project has its own three pages: that is the point of the method. The `CONTRACT.md` and `VALIDATION.md` of this folder are the method's own, for its checks; a project writes the three pages of its parts by `contract_spec.md`.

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
// "review_line.md, stated in its dev guide" : je comprends pas ce que ça veut dire.
// agent: done: "uses it as it is: nothing to copy".
// Le reader feedback, est-ce qu'il doit faire partie de la méthode ?
// agent: no. Its row stays while the file is here, so the page is true; it leaves the method at the cut, with the two pages of the last row.
// Design review et feedback.md, pourquoi ils sont "read, never copied" ?
// agent: they describe two habits of yours, with no check behind them: "reads them: nothing to copy" today, out of the method at the cut.
// Et la gate, est-ce qu'il faut la construire ? Est-ce qu'il faut que le user la construise ? Comment on fait ça ?
// agent: done: the row says it: a project starts from the example project's gate and adds its own checks. Nobody builds one from nothing.
// Après le tableau, on commence à parler de Lorisse. Pourquoi est-ce qu'on parle de Lorisse ici ? C'est chelou.
// agent: done: the sentence is gone. The setting it named still exists in the checks; it is renamed at the cut.

**Writing a page of the method.** A page says the thing as it stands, in the present tense, for any reader: no date outside the review line and a validation's run log, no story of how it came to be, no quotation. That is git's. The gate holds every page to it (`gate/check_history.ps1`); a reader's `// ` notes still in a page are counted apart, never red.
// "A page for any setup", je comprends absolument pas ce qui se passe.
// agent: reworded above, with a title that says what it is: a rule for whoever writes these pages. It belongs in the contract spec and moves there when that page is reworked.

## The revisions

The method is numbered. A revision is a stable state of these rules, named by its author once reviewed. A project may note, on a part's row, the revision that part follows (`method: r<n>`); nothing obliges a project to move to the next one. What each brought:

- **r1**: the base. A part is a folder with its three pages; the table, the gate, the guards, the review line.
- **r2**: the read is dated on the page; the table says what each part is and what came last.
- **r3**: a word after the date, ok or to rework; every step done by hand says what to do, what to see and what it proves.
- **r4**: the words on a part's three pages are its review state: the table carries no review column.
- **r5**: a validation is a short walk on a sample made for it, the same any day; a contract's clause is one promise, in a sentence or two.
// "the revisions move fast" : ça, on va pas le laisser, il faut pas faire peur aux gens. Et l'intro des révisions, c'est assez chelou, comment c'est dit. Faut juste qu'on explique comment les révisions fonctionnent.
// agent: done: three sentences on how a revision works, and "move fast" is gone.
// Et je sais pas s'il faut pas réécrire les r1 à r5, c'est quand même difficilement compréhensible.
// agent: done: one plain line each, what the revision brought and nothing else.
