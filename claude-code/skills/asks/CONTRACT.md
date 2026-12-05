# skill asks — contract

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

Human file; format: `method/contract_spec.md`. The part's stage is its row of `status.yaml`: in `design` its ids may still change; once the part has left `design` they are stable.

## 1. Role

The command `/asks`: the permission prompts of every machine, read from their log, grouped by kind, a rule proposed for each, for the owner of the setup.

## 2. Does and does not

- shows one table of the prompts by kind and says why each kind prompted
- proposes one line per kind: a list rule, a wording line, a habit rule, or nothing

Does not:
- change a list or install it without the owner's word → `lists`, `install`
- write the log → the asks hook of `claude-code/hooks`

## 3. Depends on

Claude Code's skills. The asks log's line shape, `time | verdict | folder | kind | the call`.

## 4. The audit

We want each prompt seen once as a kind, so the lists grow by rule and not by tired yeses.

- **C-4.1** The logs of every machine are read; the table has one row per kind: its verdict counts, the first and last time, one example call.
- **C-4.2** A call let through on an up-front grant is counted apart from one let through on a yes.
- **C-4.3** Each kind asked more than once across sessions gets its reason: a rule missing, a chain or a pipe, an interpreter or a download, the classifier's doubt.
- **C-4.4** No proposal ever allows an interpreter, a download, a force push, a history rewrite, a recursive delete, a write under a data folder or a key file.
- **C-4.5** Nothing is written until the owner says which lines to apply.
- **C-4.6** `/asks` works from a clone in any folder: nothing in it names a folder of one machine.
## 5. Behaviour

| Situation | Reaction |
|---|---|
| the owner says "the asks" | The agent picks the skill; the run is the one typed |
| the owner applies lines | they go in `claude-code/lists/settings.user.json`, then the install runs |

## 6. Non-goals

No rule applied by itself, no prompt silenced that must prompt.
