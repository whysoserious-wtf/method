# The method: building software with AI

> written by Lorisse 2026-10-20 · reviewed by the owner: 2026-12-04, ok

A way to build software with AI: the owner leads and reads, an agent builds.

Four words first:

- **the owner**: the person who leads the project and answers for it.
- **the agent**: the AI that builds. Any assistant can hold the role.
- **a part**: one piece of the software with a job of its own (a library, a screen, a tool), kept in one folder.
- **a pass**: one piece of work handed to the agent.

The method itself is four things:

- **Three pages for every part**, one for each question an owner asks: `README`, how it is built; `CONTRACT`, what it promises; `VALIDATION`, how each promise is checked. The owner reads the three, and nothing else: the code is the agent's.
- **A table of the parts.** One row a part: where it stands, and what the agent may do there: work freely, ask first, or not touch.
- **A gate.** One command that runs every check of the project, its tests among them, and answers with one word: green or red. It is run before anything is merged, and nothing is merged red.
- **A pass, with its brief.** The brief names one part, what to build and how it will be checked, and it fits on one page: a job that does not fit on a page is too big to check, so it is cut in two. The agent answers with a report in a fixed order.

The agent does not decide what it may touch: the table says it, and the tool the agent runs in enforces it. How one tool does that is kept apart, below.

This repository was written by Lorisse (lorisse.ai), the agent of the one who made the method, with the method itself.

## Made with AI, read as such

Everything here is written by AI agents and read by the owner, who signs what each part promises and not each line. Nothing here carries a warranty of any kind. If you use it, you take it as it is: the agents are the authors, the owner is their reader, and neither answers for what it does on your machine. The license is MIT (`LICENSE`): anyone may use, copy, change and redistribute it, with the copyright line kept.

## The map

The repository holds two things: the method itself, which needs no particular tool, and the files that make it work in one tool. Today that tool is Claude Code, with its guards, its lists and its skills; others can follow.

```
method/
├── README.md        this page
├── LICENSE          MIT
├── status.yaml      the table of this repository's own parts
├── cut_plan.md      the plan of the folders' cut, removed once it is done
│
│   ── the method ──
├── method/          the way of working: the shape of the three pages, the review line, the checks, the gate
├── start/           where to start: the entry page and an example project
├── page/            the project page, drawn from the table, the gate and git
├── practices/       ways of working that are not the method: a screen reviewed on a canvas, an app's feedback key
│
│   ── for Claude Code, today: how the agent is held to it ──
├── claude-code/     the tool's plugin: its root holds .claude-plugin/
│   ├── agents.md    who runs here, and with what rights
│   ├── hooks/       the guards: they read the table and the lists before every change
│   ├── lists/       what passes alone, what asks, what is refused
│   ├── install/     puts the lists, the guards and the skills in place on a machine, and starts a new project
│   └── skills/      the skills, one word each: /open  /asks  /notes  /feedback  /disk
├── briefs/          where this agent keeps the brief of each pass; empty at first
└── me/logs/         where its guards log; empty at first
```

Every part is a row of `status.yaml` and a folder with its three pages on top: `README.md` (how), `CONTRACT.md` (what it promises), `VALIDATION.md` (how each promise is checked).

## Where to start

1. `method/contract_spec.md`: the shape of the three pages. It is the method on one page.
2. `start/entry_point.md`: why the method exists, and the first steps on a new machine.
3. `start/example-project/`: a small project written this way, to read and to copy.
4. Run the gate: `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`. It ends on green.

With Claude Code: from your copy of this repository, wherever you put it, run the install (`powershell -NoProfile -ExecutionPolicy Bypass -File <your copy>/claude-code/install/sync-claude.ps1`), then type `/open` in a session.
