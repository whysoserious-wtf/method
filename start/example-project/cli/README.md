# cli

> written by the agent 2026-11-12 · reviewed by the owner: not yet

The command line of the converter: `unitconv.ps1 <value> <from> <to>`.

## How it is built

- `unitconv.ps1` reads the three arguments, calls `Convert-Unit` of `convert/convert.ps1` and prints one line; `-List` prints the units.
- The value is read and printed in the invariant culture, so a dot is the decimal mark on every machine.
- `test_cli.ps1` runs it in its own process for each case; the project's gate runs it.
