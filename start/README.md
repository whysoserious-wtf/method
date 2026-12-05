# The method: building software with an AI

> written by the agent 2026-10-25 · reviewed by the owner: not yet

A way of working for a person who leads and an AI that builds. You say what a part must do and you
read three pages of it; the AI writes the code, the tests and the pages, on a branch of its own, and
stops when its gate is red. The rules that matter are not prose: the tool enforces them. In these
pages the AI that leads the work with you is called the agent; any
assistant can hold the role.

This repository is the method, MIT licensed (`LICENSE`: use, copy, change and redistribute it, the copyright line kept, no warranty).
Every page arrives unreviewed, and every name left in a page is a placeholder in angle brackets.

## What it is made of

- **Three pages a part**: `README.md` (how it is built), `CONTRACT.md` (what it promises, one checkable sentence a clause), `VALIDATION.md` (how each promise is checked: by the gate, and a short walk by hand). Their format is `method/contract_spec.md`.
- **The table**: `status.yaml` at a project's root, one row a part, its stage and what an agent may do there (`open`, `auto`, `ask`, `locked`).
- **A pass**: one part built by the AI in its own worktree, on its own branch, from a brief of one page in `briefs/`; one commit when the gate is green; you read the three pages and merge.
- **The gate**: one script, green or red, the first red stops.
- **The guards**: the lists of what runs, what asks and what is refused, and three hooks that apply them on every call (`claude-code/lists/`, `claude-code/hooks/`).

## Start

The whole story, with the why of each step, is `start/entry_point.md`: its section 6 installs it,
its section 7 lets you see the rules bite. Section 6, in short:

1. Install Claude Code and sign in.
2. Make your own repository from this one (on GitHub, **Use this template**, GitHub's own button on a template repository), private, yours, and clone it into any folder you like. Nothing is edited: the install writes the folder it runs from
   into the lists, the hooks and the junctions, and the skills find the repository from where they are.
   (`LORISSE_REPO`, an environment variable, names your clone for the method's copies check
   `check_method.ps1` when it runs in another project.)
3. Run the install once, from your clone:
   `powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/claude-code/install/sync-claude.ps1`
   (forward slashes; the folder in double quotes when it holds a space).
4. Open `~/.claude/settings.json`: three hooks under `hooks`, three lists under `permissions`.
5. Run the hooks' cases: `powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/claude-code/hooks/test_hooks.ps1` ends on `hooks: ALL GREEN`.
6. In a project of the method (the example, `start/example-project/`, is one), type `/open`.

Then your copy's gate, every test of the method in one run: `powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/method/gate/verify.ps1` ends on `ALL GREEN`.

Two ways to take it: as a Claude Code plugin, since the repository's `claude-code/` folder is one (`claude-code/.claude-plugin/plugin.json`, `claude-code/skills/`, `claude-code/hooks/`), with `claude --plugin-dir <your clone>/claude-code`, which loads the five skills and the three hooks with no install, the Claude desktop app included; or by the install script of step 3, which puts the lists and the hooks at user level for every folder.
The plugin taken from a marketplace is copied to a cache where its hooks find no repository and refuse every shell call: the plugin way needs `--plugin-dir` on your clone's `claude-code/`, or `LORISSE_REPO` set to your clone.
The lists file `claude-code/lists/settings.user.json` keeps the generic rows only: the reads, the builds and tests of cargo and npm, the method's scripts one rule each, the three hooks, the asks and refusals that name nobody's project; git has no rule, the shell hook judges it.
The rows that name your own repositories, data folders and key files are yours to add: `claude-code/lists/settings.example-rows.json` holds them, each with a line saying what to adapt.

## The commands you get

| Command | What it does |
|---|---|
| `/open` | at the start of a session: what came in, the table of the folder you are in, its state page, what waits for your read, the gate's last result |
| `/asks` | reads the log of the permission prompts, groups them by kind, proposes rules; applies nothing without your word |
| `/feedback` | reads the feedback notes an app of yours left in its `feedback/` folder, answers each, marks them read (also on your words "check the feedbacks") |
| `/notes` | reads your notes and read marks in the documents, answers each under it, dates the review line from your read mark |
| `/disk` | says what the builds weigh; `/disk prune` removes the safe folders |

Each is a skill, a folder of `claude-code/skills/` with its `SKILL.md` and its three documents; the install makes each user-level as a junction.

## The rest

The idea, the layers, what is refused and why, what you get and what you do not: `start/entry_point.md`. The map of the repository, the disclaimer and the license: the root `README.md`. This page says only how to start.

## This folder

| File | What |
|---|---|
| `entry_point.md` | the page for the person who installs it: the idea, the layers, the install, the walk that checks it |
| `example-project/` | a made-up project of the method, a command-line unit converter: two parts with their three documents and their cases, a locked conventions page, its table, its gate (`scripts/verify.ps1`); the walk's locked and ask rows are its rows |
| `placeholders.psd1` | the replacements and the watched names, read by the project page and the gate; empty at first, yours to fill |

