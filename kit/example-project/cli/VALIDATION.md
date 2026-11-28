# cli — validation

> written by the agent 2026-11-12 · reviewed by the owner: not yet

Human file; format: the method's contract spec, `method/contract_spec.md` of your agent's repository.

| Last run | Where it stands | Waiting on |
|---|---|---|
| never | no step walked | your walk of H-1, two minutes |

This part is validated two ways:

- **By the gate**: the part's cases, which run the command line in its own process. Promise by promise, it is in the table at the end.
- **By hand**: one step in a terminal at the project's root, to read the line as a person reads it. It changes nothing: the converter keeps no state.

## Before you start

1. In a terminal at the project's root, run `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1`.
   - See: its last line, `verify: ALL GREEN`.

## The command line

- [ ] **H-1** A conversion is one line, and a wrong call says what is wrong.
  It proves C-4.1 and C-4.3: the answer is read at once, and a mistake gets a sentence, never a stack trace.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File cli/unitconv.ps1 12 km mi`.
     - See: `12 km = 7.4565 mi`.
  2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File cli/unitconv.ps1 12 kg m`.
     - See: `unitconv: kg is a mass, m a length: no conversion`.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here, and for the assistant; nothing here is yours to read. The kinds: **output**, the line printed; **exit**, the exit code.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | 2 tests · output | H-1 |
| C-4.2 | 1 test · output | — |
| C-4.3 | 2 tests · output, exit | H-1 |

## Run log
| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
