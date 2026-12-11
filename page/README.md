# page — the project page

> written by Lorisse 2026-11-04 · reviewed by the owner: not yet

This part makes the project page: one file under `target/` that shows where a repository stands, opened in a browser or inside a host's frame. One script reads the repository and writes the page and its data; the page counts nothing, it draws what the script wrote. The owner runs it after the gate; a host, any tool that shows the page in a frame of its own, runs it too.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **the data**: one JSON object, `project_view.json`, holding every figure and line the page draws.
- **the road file**: `road.yaml` at the repository's root, else under `docs/`: the project's name, the agent's, the owner's moves, the pick, the steps, the kinds, the target, the sessions' subjects.
- **the pick**: the pages worth the owner's read now, written by hand by the agent in the road file.
- **a kind**: a group of files the code chart counts apart (rust, front, docs, ...), the project's own or the default list.
- **a family**: parts folded into one row of the table.
- **the counter**: the token counter beside the page, `claude-code/tokens/`, which writes `usage.json` and `passes.json`.

## The folder layout

```text
page/
├── project_view.ps1    the generator: reads the repository, writes the data and the page
├── areas.ps1           the kinds and the files that count no line; dot-sourced by the generator
├── project_page.html   the template: the style, and the script that draws each block from the data
├── style.css           the shared stylesheet; every colour of the page is one of its tokens
├── walk_sample.ps1     makes target/walk-sample/, the walk's own made-up repository, and its page
└── test_page.ps1       the cases, over fixtures under target/
```

## The flow

```text
the repository ─▶ project_view.ps1 ─▶ the counter, when there is one ─▶ check_reviews.ps1 -Json
               ─▶ project_view.json ─▶ project_page.html ─▶ the page under target/
```

1. **the repository ─▶ project_view.ps1**: the rows of `status.yaml`, one line each, a row in braces; each part's validation steps and run log, and for a part cut in pages each page's three pages under its `specifications/`; git's tracked files and its first-parent changes by week, through `areas.ps1`; the gate's last run as the gate recorded it; the road file.
2. **─▶ the counter**: when `claude-code/tokens/` stands beside the generator's repository, its `usage.ps1` and `passes.ps1` run first; with `-NoTokens`, or no counter, the last two files are read as they are.
3. **─▶ check_reviews.ps1 -Json**: the review report says which pages wait for the owner; the generator runs its own copy, beside it, else the one in `method/checks/` of its own repository, never one of the repository it reads.
4. **─▶ project_view.json ─▶ project_page.html**: everything gathered into one object, poured into the template's data block; what could not be read goes to the data's `warnings`, printed as well.

## The API

- **the owner**: `project_view.ps1 -Json -Html -Open`, after the gate.
- **a host**: these files, or its own copy of them, run with `-Root <repository>`.
- **another repository's page**: `-Root <repository> -Out <folder>`, nothing written into that repository.
- **the site's public copy**: `-Public -NamesFile <file>`.
- **the walk**: `walk_sample.ps1`, `-Open`.

| Screen | What it asks | What it is told |
|---|---|---|
| Dashboard | nothing: it is what opens | the parts' table, then the pick and the road side by side |
| Parts | a part, by a click or the address | one part at a time, opening on the one next thing for the owner there |
| Growth and tokens | a kind switched off, a range, dollars or tokens, thread or model | the code over time and what the tree is made of; the tokens over time and the sessions |

```text
powershell -NoProfile -ExecutionPolicy Bypass -File page/project_view.ps1 -Json -Html -Open
powershell -NoProfile -ExecutionPolicy Bypass -File page/test_page.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- each file written to `<file>.tmp-<process id>` beside it, then put in its place in one step; a file another process holds is tried again for about two seconds
- the default kinds: rust, c, front, docs, yaml, scripts, then `other`; a project's own under the road file's `areas:`, each a name and its globs, the first match wins
- the road file's hide keys: `page_hide_kinds` and `page_hide_paths`
- a moved file counted as lines removed where it was and added where it lands (`--no-renames`), so the tree and the weeks count the same files
- the families guessed from a folder's parts first, then from the names that start alike; a row's `family:` word wins
- a step to run again: git says its own lines changed after the day of its good run
- a part cut in pages: each folder of the part's `specifications/` holding a `CONTRACT.md` is a page (`PagesOf`), its ten read off its first section or clause numbered 10 or more, the pages in the order of their tens; a page's clauses and its `H-` steps added to the part's
- the sessions cut at an hour's pause off the minutes of `usage.json`, each named from the road file's `sessions:`
- the project's line: the first sentence of `start/README.md`'s first paragraph, when there is one
- the tab and the part in the address after `#` (`#parts/<part>`); an old tab's address (`#road`, `#next`, `#now`) opens the Dashboard
- what the owner switches (a kind, a range, a family unfolded) kept in the browser's local storage, keyed by the project's name; the theme under `pv-theme`
- the families open under `pv-fam`: with nothing stored there every family is open; his first click stores every family open but the one he folded, and from then on what is stored wins
- the refresh icon in the head shown only when the host gives the page a refresh
- a host that carries its own copy of these files and of the review check shows a change once it copies them again
- the time to make the page on the owner's machine: about 8 s for the generator alone, 22 s with the token counter
