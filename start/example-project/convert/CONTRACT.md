# convert — contract

> written by the agent 2026-11-12 · reviewed by the owner: not yet

Human file; format: the method's contract spec, `method/contract_spec.md` of your agent's repository. Stage `design`: the ids may change.

## 1. Role
The conversion of a value between two units of the same kind (length, mass, time, temperature), for the command line and any script of the project.

## 2. Does and does not
- converts a value between two units of one kind, both ways

Does not:
- read the command line or print anything → `cli`

## 3. Depends on
Nothing else from the repository.

## 4. Conversions
We want a result a person can check against a reference table, and a refusal that says why.
- **C-4.1** A length, a mass and a time convert by their factors: 1 km gives 1000 m, 1 lb gives 453.59237 g, 90 min gives 1.5 h.
- **C-4.2** A temperature converts between C, F and K: 100 C gives 212 F, 0 K gives -273.15 C.
- **C-4.3** A unit not in the table is refused, the unit named.
- **C-4.4** Two units of different kinds are refused, both kinds named.
- **C-4.5** A temperature below absolute zero is refused.

## 5. Behaviour
| Situation | Reaction |
|---|---|
| the same unit on both sides | the value back, unchanged |

## 6. Wanted, not promised yet
- volumes and areas

## 7. Non-goals
Currencies: their rate changes every day.
