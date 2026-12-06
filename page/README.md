# page — the project page

> written by the agent 2026-11-04 · reviewed by the owner: not yet

This folder makes the project page: one file, `target/project_page.html`, that shows where a repository stands. You open it in a browser or in the extension's tab. One script reads the repository and writes the page; the page itself counts nothing, it draws what the script counted. It runs nothing of the repository it reads. On the public copy (`-Public`) every personal name is replaced by the placeholders of the data file `-NamesFile` names before anything is written (no file named, none applies); your own page keeps the words as they are.

## The files

| File | What it is |
|---|---|
| `project_view.ps1` | the generator: reads the repository and writes the page and its data |
| `project_page.html` | the template the generator fills: the style, and the script that draws each block |
| `areas.ps1` | the areas: the kinds of files the code chart counts apart (rust, front, docs, scripts…), and the files it never counts |
| `test_page.ps1` | the tests, run by the gate |
| `walk_sample.ps1` | the walk's own repository: a made-up sample under `target/walk-sample/`, the same at each run whatever the day, and its page; `-Open` opens it. The walk by hand reads and changes that sample only, never this repository |
| `lorisse.css` | the shared stylesheet; every colour of the page is one of its tokens |

## Generate it

From the repository root, after the gate (`method/gate/verify.ps1`) so the page shows its run:

```
powershell -NoProfile -ExecutionPolicy Bypass -File page/project_view.ps1 -Json -Html -Open
```

It writes under `target/` only. When a token counter stands beside it (`claude-code/tokens/` from the root of the repository the generator sits in), it runs it first; `-NoTokens`, or no counter, reads the last `usage.json` and `passes.json` as they are. `-Root <repository>` makes another repository's page; `-Out <folder>` writes the files there instead. The road file is `road.yaml` at the repository's root, else `docs/road.yaml`: the project's name (`name:`), the agent's (`agent:`, the agent without it), your moves, the pick, the steps, the kinds.

## The page tells the truth and touches nothing

`project_view.ps1` gathers everything into one object, `target/project_view.json`, and pours it into the template's data block. Each file goes first to a `.tmp-` file beside it, then takes the file's place, tried again for a moment when another run holds it. The review check it runs is `check_reviews.ps1` beside it, else `method/checks/` of its own repository, never the one it reads. What it cannot read goes to the data's `warnings`, printed as well; the trap is a warning dropped on the way: the page draws only what the data names.

## What waits for your read

The page judges no page: it runs the method's review report (`check_reviews.ps1 -Json`) and shows what it says, a page reviewed, changed, answered or never read, and for a contract which clauses changed. The pick is the road file's `pick:`, read in its order. The report it runs is the one beside the generator, else the method's of its own repository, never a script of the repository it reads: making the page of someone else's repository must run nothing of theirs. The trap: a project that changed its own copy of the check does not see that change on its page.

## The parts and where they stand

The rows of `status.yaml` are read one line each, a row in braces; a line that is not one is named, never guessed. A part's steps are the checkbox lines of its validation page; its run log is the last table headed Date, Who, Steps, Verdict. A step is to run again when git says its own lines changed after the run's day. The families are guessed by `project_view.ps1` (a folder's parts first, then the names that start alike among the rest) and a row's `family:` word wins; the template folds them and keeps what you unfolded.

## The code over time

`areas.ps1` holds the kinds (the road file's `areas:`, else its default list) and the one list of files that count no line. The tree is git's tracked files; the weeks are git's first-parent changes, counted through the same list, so the two never disagree. A file that moves is counted as lines removed where it was and lines added where it lands. It matters when a file moves into a folder the chart leaves out: its lines must leave the chart. Followed as a rename, they would stay in the weeks while the tree has them no more, and the two would disagree. The chart starts at the first week with real lines; the target is the road file's `target:`. The rows not ours and the road file's hide keys are taken out before the kinds are summed.

## The tokens and their prices

The page counts no token: it reads `target/usage.json` (the day's tokens and dollars, each row this project's or not, a pass's or the thread's, and this project's messages by the minute) and `target/passes.json` (each pass, priced), and draws them. From the minutes `project_view.ps1` cuts the sessions at an hour's pause and gives each its subject from the road file's `sessions:`. The two files are written by a counter; for Claude Code it is `claude-code/tokens/`, with its own three pages, prices and spend record. The trap: when the counter fails, the page keeps its last figures and says their day.

## The screens

`project_page.html` draws three tabs from the data: Dashboard (the parts' table, then the pick and the road side by side), Parts, Growth and tokens; the tab and the part are the address after the `#`, and an address of a tab it does not have opens the Dashboard. What you switch (a kind, a range, a family unfolded) is kept in the browser's storage for each project. Every colour is a token of `lorisse.css`, and nothing is set inline, so the extension's policy lets the page run. The trap: the extension carries its own copy of these files, and shows an old page until it is copied again.

## The app's status page (yours only)

none

## When something on the page looks wrong

For whoever repairs these scripts, a person or an agent.

| You see | Why | Where to look |
|---|---|---|
| a wrong number | the page only draws; every number comes from the data the generator wrote | `target/project_view.json`, then `project_view.ps1` |
| the page opens on another tab than the Dashboard | the chosen tab is in the page's address, after the `#` | the address |
| a kind still switched off, a range still chosen | what you switch on the page is kept by the browser, for each project | the browser's storage for the page |
| a page "changed" though you read it | its text changed since your mark, or it holds an answer to a note of yours | the extension's what-changed view |
| a contract in "a promise changed" | a line starting `- **C-` differs from the one you marked | the same view, on that clause |
| a step "to run again" | you walked it and it was good; then the step's words were edited; the good run was for the old words | the run log's date, against the step's last change |
| no tokens for a project | `usage.json` holds no row of it, or there is no counter beside the page | `target/usage.json`, then the counter's own page (`claude-code/tokens/README.md`) |
| "the review check is not here", every page "unknown" | the generator runs only its own check: `check_reviews.ps1` beside it, else `method/checks/` of its repository | that file |
| "the token logs could not be read" over the tokens | the counter beside the page failed; the figures are of the day named | the generator's output, then run the counter alone |
| "1 row of the table could not be read: line 14" | that line of `status.yaml` is not one row in braces | that line |
| a page or a row "outside the repository" | a `pick:` entry or a row's `path` leads out of the folder read; it is never read | the road file, the table |
| a step "verdict unknown" | its run log's verdict starts with a word the page does not know | the run log's row |
| a kind of files missing from the code chart | the kinds are the road file's `areas:`, else the default list; `page_hide_kinds` and `page_hide_paths` hide some | the road file |
| no refresh icon in the head | it shows only inside the extension, never in a browser | — |
| the extension shows an older page than the browser | the extension carries its own copy of seven of these files and of the review check | copy them again into its `media/page/`, repackage |
| a slow build | about 8 s for the generator alone here, 22 s with the token counter | `-NoTokens` skips the counter |

What it promises: `CONTRACT.md`. How to see it: `VALIDATION.md`.
