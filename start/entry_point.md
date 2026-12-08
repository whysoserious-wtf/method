# Where to start

> written by Lorisse 2026-12-05 · reviewed by the owner: 2026-12-07, ok

The method is a way to build software with an AI: the owner leads, the agent builds. The owner says what a part must do and reads three pages of it; the agent writes the code, the tests and those pages. This page is the first to read: what you are holding, and the first steps.

## What you are holding

What travels is the method one setup turned into files: the working rules, the scars that became rules, the contract spec, the checks, the gate. It imposes no rule of its own on your projects beyond its pages: every user patches their own scars into their own rules, in their own copy; the method is the first-aid box, the rules its first user already paid for.

It is a template repository under the MIT license (`../LICENSE`): "Use this template" makes your own repository, private and yours. Anyone may use, copy, change and redistribute it, the copyright line kept, with no warranty.

## The words

- **The owner**: the person whose software it is, who decides and reads.
- **The agent**: the AI that writes; any assistant can hold the role.
- **A part**: a piece of the software that does one thing, with its three pages.
- **A pass**: one sitting of the agent on one part, from a brief that fits a page.

## The first steps

1. **Get your copy.** On the method's repository, "Use this template", keep the new repository private, and clone it into any folder.
2. **Read the format.** `../method/contract_spec.md` is the method on one page: how a part's README, CONTRACT and VALIDATION are written.
3. **Look at a project that follows it.** `example-project/` is a made-up unit converter: two parts with their three pages, its table (`example-project/status.yaml`) and its gate.
4. **Start your own.** In a terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/start/new-project.ps1 -Path <folder> -Name <name>`; it makes the table, the three pages of a first part from the templates, the agent's reading order (`AGENTS.md`), the copies of the method's pieces and a gate.
5. **Run the gate.** One command, green or red: `powershell -NoProfile -ExecutionPolicy Bypass -File <folder>/scripts/verify.ps1`. Nothing is kept while it is red.
6. **Give the agent its rules.** The method does not depend on one assistant. Another tool needs its own; for Claude Code, see `../claude-code/README.md`. Claude Code is added to a project by its own step, `../claude-code/install/add-to-project.ps1`.

## What to read next

- `../README.md`: the method in four things, and the map of this repository.
- `../method/README.md`: the rules, the checks, and what a project copies.
- `../method/review_line.md`: how an owner and an agent talk inside a page.
