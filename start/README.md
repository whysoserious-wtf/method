# start — where a newcomer begins, and how a project starts on the method

> written by Lorisse 2026-12-05 · reviewed by the owner: 2026-12-08, ok

A way of working for a person who leads and an AI that builds: this folder is the way into it. It holds the page to read first, a small example project to read and copy, and the command that makes any folder a project on the method. What the command promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **The method**: the three pages of a part, the table, the gate and the pass, as the root `README.md` says them.
- **A project on the method**: a repository with its table (`status.yaml`), the three pages at its root, its agent's reading order (`AGENTS.md`), its copies of the method's pieces and its own gate.
- **The method's copies**: the pieces a project carries as they are in this repository (the contract spec, the review line, the table's header, the checks), compared by the project's gate, which notes a copy that differs and is never red for it.

## What is in it

- `entry_point.md`: the one path into the method, step by step; the page a newcomer follows.
- `example-project/`: a made-up project of the method, a command-line unit converter: two parts with their three pages and their cases, a locked conventions page, its table and its gate; its `README.md` is its front page.
- `new-project.ps1`: one command that makes a folder a project on the method, each piece taken from this repository as it stands; `test_new_project.ps1` holds its cases, on made-up folders under `target/new-project-test/`; its groups of cases share nothing, so `-Slice <k> -Of <n>` runs a slice of them under `target/new-project-test-<k>-of-<n>/`, the gate running the slices side by side and summing their counts.
- `project/verify.ps1`: the gate a new project gets, its last line `green` or `red`, with one marked place for the project's own checks.

## Where to start

1. A newcomer follows `entry_point.md`, and needs nothing else of this folder first.
2. To work on the command: `CONTRACT.md`, what it promises, then `new-project.ps1` and its cases, `test_new_project.ps1`.

`METHOD_REPO`, an environment variable, names your clone for a project's copies check when the clone is not at its default place.
