# unitconv — a made-up project, to see the method on something small

> written by Lorisse 2026-12-11 · reviewed by the owner: not yet

A command-line unit converter in PowerShell, written the way the method asks. It is an example: small enough to read whole in ten minutes, real enough that its gate runs. It is for a newcomer who wants to see the three pages, the table and the gate at work before starting a project of their own.

## The words

- **A unit**: a name the converter knows (`km`, `mi`, `lb`), with its kind: a length, a mass, a time or a temperature.
- **A conversion**: a value taken from one unit to another of the same kind.
- **The table**: `status.yaml`, one row a part, with what the agent may do there.

## What is in it

```
example-project/
├── status.yaml          the owner's table: four rows, one open, two that ask, one locked
├── convert/             a part: the conversion, its three pages and its cases
├── cli/                 a part: the command line, its three pages and its cases
├── docs/                the development guide, the coding conventions (locked), the review line
├── AGENTS.md            what an agent reads first, in order
├── agents.yaml          who builds what
└── scripts/verify.ps1   the gate
```

## Where to start

Every command below is run from this folder.

1. Read `status.yaml`, the table. Its column `edits` says what the agent may do in each part: `convert` is open, `cli` asks first, the coding conventions are locked.
2. Read one part's three pages, `convert/`: `CONTRACT.md`, what it promises, one line a promise; `VALIDATION.md`, how each promise is checked; `README.md`, how it is built.
3. Run the gate: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1`. In a few seconds it ends on `verify: ALL GREEN`.
4. Try the converter: `powershell -NoProfile -ExecutionPolicy Bypass -File cli/unitconv.ps1 12 km mi` prints `12 km = 7.4565 mi`.
5. Break a promise, to see what the gate is for. In `convert/convert.ps1`, change the factor of `km` from `1000.0` to `100.0` and run the gate again: it names the two cases that fail and ends on `FAILED: convert\test_convert.ps1`. Put `1000.0` back: green again.
