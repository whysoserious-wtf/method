# The method: building software with an AI

> written by the agent 2026-10-20 · reviewed by the owner: not yet

A way to build software with an AI, for a person who leads and an agent that builds: three pages for every part (how it is built, what it promises, how each promise is checked), a table of the parts and what an agent may do in each, a pass that builds one part on its own branch, a gate that says green or red, and permissions written as lists, with hooks that enforce them. In these pages the AI that leads the work with you is called the agent; any assistant can hold the role. The agent of the one who made this method is Lorisse, of lorisse.ai. `kit/entry_point.md` says how to start.

## Made with AI, read as such

Everything in this repository and in the projects it describes is written by AI agents
(Claude, through Claude Code), on the best stack the owner has access to today: good,
affordable, easy to use; it will change, the way of working stays. The owner reviews what his current task needs: a crate's README, its contract,
its validation steps, the pages of this repository; he runs the by-hand steps when they
are run. The code, the tests and most of the prose are in the agents' hands. Nothing here
carries a warranty of any kind. If you use it, you take it as it is: the agents are the
authors, the owner is the reader, and neither answers for what it does on your machine.
The license is MIT (`LICENSE`, https://choosealicense.com/licenses/mit/): anyone may use, copy, change and redistribute it, with the copyright line kept, and no warranty comes with it.

## The map

The repository holds the method's parts, each a folder with its three pages, and two places of yours, empty at first: `briefs/`, where a pass's brief is written, and `me/logs/`, where the guards log.

```
method/
├── README.md            this map
├── status.yaml          the table: one row per part below, its stage and what an agent may do there
├── agents.md            every agent on one page: who runs, where, what it may write
├── LICENSE              MIT
├── .claude/
│   ├── README.md        the walkthrough of the skills: when you type one, what it does
│   └── skills/          /open  /feedback  /notes  /asks  /disk: a folder each, its SKILL.md and three documents
│
│   ── the parts: each a folder with README · CONTRACT · VALIDATION on top, its scripts inside ──
├── kit/                 start here: the entry page, the page of the folder, the example project
├── method/              the way of working: the contract spec, the review line, the checks, the gate, the hooks
├── lists/               the allow / ask / deny lists, and the lint that guards them
├── install/             the scripts that put the lists, the hooks and the skills in place on a machine, and start a new project
├── page/                the project page, generated from the table, the gate and git
│
│   ── yours, empty at first ──
├── briefs/              a pass's brief, one page a part
└── me/
    └── logs/            the guards' logs: one line per permission prompt, one line per day of spend
```

## The parts

Every part is a row of `status.yaml` and reads like a crate: `README.md` (how), `CONTRACT.md` (what it promises), `VALIDATION.md` (how each promise is checked), its scripts inside. Two folders hold no contract of their own: `kit/`, the entry page and the example project, and `.claude/`, the walkthrough and the skills, each skill a part with its three documents.

## Yours: `briefs/` and `me/logs/`

`briefs/` holds the brief of each pass, one page a part: written before the pass by the AI that leads the work, read by the one that builds, with the part, the files it may touch, the checks and the order of its report. `me/logs/` holds what the guards write: one line per permission prompt, which `/asks` reads, and one line per day of spend. Both arrive empty.

## Where to start

1. `kit/entry_point.md`: the idea, the layers, the walk on a new machine.
2. `kit/README.md`: the method in five lines and how to adopt it.
3. The install, from your clone wherever it is, nothing to edit: `powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/install/sync-claude.ps1`, then `/open` in Claude Code.
4. The gate, your copy checked: `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1` ends on `ALL GREEN`.
5. The project page: `powershell -NoProfile -ExecutionPolicy Bypass -File page/project_view.ps1 -Html -Open` renders the parts, the gate, the tree and the tokens.

## What never enters this repository

- A key, a token, a password, a code, an IBAN.
- An email address, a phone number, a street address, a work account. Your GitHub login is the one name that may appear.
- Anything about your family, health, money or private life.
- Customer names; the company you work for and its products by name. A work project appears only as how the owner worked and decided, never the product's internals.

The rule the agent holds to when unsure: leave it out. The names it watches are `kit/placeholders.psd1`, empty at first and yours to fill; the gate reads every file against them and goes red on one left in.
