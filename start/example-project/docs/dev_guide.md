# unitconv — development guide

> written by Lorisse 2026-11-12 · reviewed by the owner: not yet

The rules of the road for unitconv, a command-line unit converter in PowerShell.

## Layout

```
unitconv/
├── README.md            the front page: what the project is, where to start
├── status.yaml          the owner's table: one row per part, what an agent may do there
├── agents.yaml          who builds what, and when each one stops
├── AGENTS.md            the reading order of an agent
├── convert/             the conversion: the table of units and Convert-Unit, its three documents
├── cli/                 the command line, its three documents
├── docs/                this guide, the coding conventions (locked)
└── scripts/verify.ps1   the gate
```

## The hard rules

- **The table decides.** `convert` is open, `cli` asks once a session, the coding conventions are locked: the edit hook reads the row before every edit.
- **The gate before a commit.** `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1` runs every part's cases and checks the table; an agent commits only when it prints `verify: ALL GREEN`, on an `agent/<task>` branch, never on `main`.
- **A part is a folder with its three documents**: `README.md` (how), `CONTRACT.md` (what it promises), `VALIDATION.md` (how each promise is checked), written as the method's contract spec says (`method/contract_spec.md` of your agent's repository).
- **Nothing downloaded.** The project needs Windows PowerShell 5.1 and nothing else.
