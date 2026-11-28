# convert

> written by the agent 2026-11-12 · reviewed by the owner: not yet

The conversion of a value from one unit to another: one function over one table.

## How it is built

- `convert.ps1` holds the table of units (each a kind and a factor to the kind's base unit: the metre, the gram, the second) and `Convert-Unit`, dot-sourced by the command line.
- A temperature has no factor: it goes through the kelvin, so any of the three scales converts to any other.
- `test_convert.ps1` is the part's cases; the project's gate runs it.

## Adding a unit

One line in the table, then a case in `test_convert.ps1`. A new kind needs its base unit named in the comment above the table.
