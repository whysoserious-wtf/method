# skill asks — contract

> written by Lorisse 2026-11-10 · reviewed by the owner: 2026-11-28, ok

## 1. Role

The command `/asks`: the permission prompts of every machine, read from their log, grouped by kind, a rule proposed for each, for the owner of the setup.

## 2. Does and does not

Does:
- shows one table of the prompts by kind and says why each kind prompted
- proposes one line per kind: a list rule, a wording line, a habit rule, or nothing

Does not:
- change a list or install it without the owner's word → `lists`, `install`
- write the log → the asks hook of `claude-code/hooks`
- apply a rule by itself, or silence a prompt that must prompt → nobody, by decision: every change of what an agent may do is the owner's word

## 3. Depends on

Claude Code's skills. The asks log's line shape, `time | verdict | folder | kind | the call`.

## 4. The audit

We want each prompt seen once as a kind, so the lists grow by rule and not by tired yeses. The clauses: one row per kind (C-4.1), a grant counted apart (C-4.2), the reason of a kind asked again (C-4.3), what no proposal allows (C-4.4), nothing written unasked (C-4.5), a clone in any folder (C-4.6), a rule that fires and how wide it is (C-4.7).

- **C-4.1** The logs of every machine are read; the table has one row per kind: its verdict counts, the first and last time, one example call.
- **C-4.2** A call let through on an up-front grant is counted apart from one let through on a yes.
- **C-4.3** Each kind asked more than once across sessions gets its reason: a rule missing, a chain or a pipe, an interpreter or a download, the classifier's doubt.
- **C-4.4** No proposal ever allows an interpreter, a download, a force push, a history rewrite, a recursive delete, a write under a data folder or a key file.
- **C-4.5** Nothing is written until the owner says which lines to apply.
- **C-4.6** `/asks` works from a clone in any folder: nothing in it names a folder of one machine.
- **C-4.7** A rule the skill proposes is in the shape that fires, and comes with one line naming another call it would let through.

## 5. Behaviour

| Situation | Reaction |
|---|---|
| the owner says "the asks" | The agent picks the skill; the run is the one typed |
| the owner applies lines | a rule of his own goes in his own file, `local/settings.own.json`; a rule for every clone goes in `claude-code/lists/settings.user.json`; then the install runs |

## 6. Wanted, not promised yet

none
