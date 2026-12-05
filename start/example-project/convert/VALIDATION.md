# convert — validation

> written by the agent 2026-11-12 · reviewed by the owner: not yet

Human file; format: the method's contract spec, `method/contract_spec.md` of your agent's repository.

| Last run | Where it stands | Waiting on |
|---|---|---|
| never | no step walked | your walk of H-1, one minute |

This part is validated two ways:

- **By the gate**: the part's cases, one or more a promise: a value by its factor, a temperature through the kelvin, each refusal and its reason. Promise by promise, it is in the table at the end.
- **By hand**: one step in a terminal at the project's root, to see a value anyone can check in a reference table. The command line is the tool that shows it; the factor is this part's.

## Before you start

1. In a terminal at the project's root, run `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1`.
   - See: a line `convert: ALL GREEN` with its count of cases, and the last line, `verify: ALL GREEN`.

## A reference value

- [ ] **H-1** A mile is the international mile.
  It proves C-4.1: the factor is the one any reference table gives, so a wrong constant is seen by a person, not only by a test written from the same constant.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File cli/unitconv.ps1 1 mi km`.
     - See: `1 mi = 1.6093 km`.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here, and for the assistant; nothing here is yours to read. The kinds: **output**, the value given back; **refusal**, the reason thrown.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | 4 tests · output | H-1 |
| C-4.2 | 2 tests · output | — |
| C-4.3 | 1 test · refusal | — |
| C-4.4 | 1 test · refusal | — |
| C-4.5 | 1 test · refusal | — |

## Run log
| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
