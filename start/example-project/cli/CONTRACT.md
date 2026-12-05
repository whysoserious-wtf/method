# cli — contract

> written by the agent 2026-11-12 · reviewed by the owner: not yet

## 1. Role
The command line a person types to convert a value, on Windows PowerShell 5.1.

## 2. Does and does not

Does:
- prints one line per call: the result, the list of units, or why the call is wrong

Does not:
- convert → `convert`
- ask a question while it runs → nobody, by decision: one call, one line, so a script can use it

## 3. Depends on
`convert`. Nothing else from the repository.

## 4. The line printed
We want a line a person reads at a glance and a script can parse. The clauses: the conversion line (C-4.1), the list (C-4.2), a wrong call (C-4.3).
- **C-4.1** A conversion prints `<value> <from> = <result> <to>`, the result rounded to four decimals, a dot as the decimal mark.
- **C-4.2** The list prints every unit known on one line.
- **C-4.3** A wrong call prints one line saying why and exits 1.

## 5. Behaviour
| Situation | Reaction |
|---|---|
| no argument | the usage line, exit 1 |

## 6. Wanted, not promised yet
- none
