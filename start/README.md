# start — where a newcomer begins, and how a project starts on the method

> written by Claude (Opus 5.5) 2026-12-05 · reviewed by the owner: not yet

A way of working for a person who leads and an AI that builds: this folder is the way into it. It holds the page to read first, a small example project to read and copy, and the command that makes any folder a project on the method. What the command promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **The method**: the three pages of a part, the table, the gate and the pass, as the root `README.md` says them.
- **A project on the method**: a repository with its table (`status.yaml`), the three pages at its root, a dev guide, its copies of the method's pieces and its own gate.
- **The method's copies**: the pieces a project carries as they are in this repository (the contract spec, the review line, the table's header, the checks, the edit guard), compared by the project's gate.

## What is in it

- `entry_point.md`: the page for the person who installs it: the idea, the layers, the install, the walk that checks it.
- `example-project/`: a made-up project of the method, a command-line unit converter: two parts with their three pages and their cases, a locked conventions page, its table and its gate.
- `new-project.ps1`: one command that makes a folder a project on the method, each piece taken from this repository as it stands; `test_new_project.ps1` holds its cases, on made-up folders under `target/new-project-test/`.
- `project/verify.ps1`: the gate a new project gets, its last line `green` or `red`, with one marked place for the project's own checks.

## Where to start

1. Read `entry_point.md`: why the method exists, and the first steps on a new machine.
2. Read `example-project/`, its `status.yaml` first, then one part's `README.md`, `CONTRACT.md`, `VALIDATION.md`.
3. Start a project of your own: `powershell -NoProfile -ExecutionPolicy Bypass -File start/new-project.ps1 -Path <folder> -Name <name>`, then its gate, `powershell -NoProfile -ExecutionPolicy Bypass -File <folder>/scripts/verify.ps1`, ends on `green`.
4. With Claude Code: `claude-code/install/sync-claude.ps1` puts the lists, the guards and the skills on the machine (the steps are `entry_point.md`'s section 6); `METHOD_REPO`, an environment variable, names your clone for a project's copies check when the clone is not at its default place.
