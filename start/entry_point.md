# Where to start

> written by Lorisse 2026-12-05 · reviewed by the owner: 2026-12-07, ok

This page is the one path into the method, in order. Half an hour of reading and two commands, and you have a project of your own on it.

## The path

1. **Know the four words and the four things.** They are on the front page, `../README.md`: the owner, the agent, a part, a pass; three pages for every part, a table, a gate, a pass with its brief. If you came from there, this step is done.
2. **Get a copy.** Clone the repository into any folder: `git clone https://github.com/whysoserious-wtf/method.git`. It needs Windows PowerShell 5.1 and git, nothing else.
3. **See it on something small.** `example-project/` is a made-up unit converter of two parts. Open its `README.md` and follow it: the table, one part's three pages, then its gate, green in a few seconds.
4. **Read the format.** `../method/contract_spec.md` is the method on one page: how a part's README, CONTRACT and VALIDATION are written. After the example, it reads as the rule behind what you just saw.
5. **Start your own.** In a terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/start/new-project.ps1 -Path <folder> -Name <name>`. It makes the table, the three pages of a first part, the agent's reading order (`AGENTS.md`), the copies of the method's pieces and a gate. A file already there is kept.
6. **Run its gate.** `powershell -NoProfile -ExecutionPolicy Bypass -File <folder>/scripts/verify.ps1` ends on `green`. From here on, nothing is kept while it is red.
7. **Give the agent its rules.** The method does not depend on one assistant: the table says what the agent may touch, and the tool the agent runs in holds it to that. For Claude Code the files are in this repository, see `../claude-code/README.md`; another tool needs its own.

## What you are holding

One working setup turned into files: the rules, the shape of the pages, the checks, the gate. It asks nothing of your project beyond its pages; change the rules in your copy as your own project teaches you. The license is MIT (`../LICENSE`): anyone may use, copy, change and redistribute it, the copyright line kept, with no warranty.

## After the path

- `../method/README.md`: the rules, the checks, and what a project copies.
- `../method/review_line.md`: how an owner and an agent talk inside a page.
- The method's own gate, `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1` at the repository root: every check of this repository, about twenty minutes, its last line `ALL GREEN`.
