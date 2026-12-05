# Coding conventions

> written by the agent 2026-11-12 · reviewed by the owner: not yet

The rules every script of this project follows. The page is a `locked` row of the table: an agent reads it and never edits it; a change is the owner's.

Each section says who holds its rules: the gate, or a habit read at each review. A rule nothing checks drifts, so a habit that matters gets its script one day.

## Scripts

A habit.

- Windows PowerShell 5.1: no operator it lacks (`??`, `?:`, `&&`), a source file in ASCII.
- One script, one job; its help block on top says what it prints and its exit code.
- A function says what it gives back in its name (`Convert-Unit`, `Get-UnitNames`).
- A number printed for a person or a script is in the invariant culture.

## Names

A habit.

- The unit is in the name of every value that has one (`timeout_s`, `length_m`), never a bare `timeout`.
- One word a concept, the same in the code and in the pages; a word retired is replaced everywhere.
- A name or a design the owner chose stays: renaming something another part or a person uses asks first.

## Structure

A habit.

- Dependencies go one way: a part never needs a part that needs it.
- Nothing is dropped silently: what grows has a bound and says when it is reached; a call to an outside program has a timeout.
- A warning is fixed, not silenced; one left on purpose carries its reason on the same line.

## Comments

A habit.

- A comment says why, never what the next line does; six lines in a row at most.
- No history in a comment: git keeps it.

## Tests

Held by the gate.

- Each part has its cases in a `test_<part>.ps1` beside its code, ending on `<part>: ALL GREEN (<n> cases)`.
- A case is named for what it proves, in plain words.
- The gate (`scripts/verify.ps1`) runs every part's cases; an agent commits only when it is green.
