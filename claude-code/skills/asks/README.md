# skill asks — the permission prompts read by kind, a rule proposed for each

> written by Lorisse 2026-11-10 · reviewed by the owner: 2026-11-28, ok

`/asks` reads the log of the permission prompts, groups them by kind, says why each prompted and proposes one rule a kind; nothing is applied without the owner's word. The owner types it, or the agent picks it on the words "the asks": the run is the same, and it changes nothing.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **the asks log**: `local/logs/asks-<machine>.log`, one line a prompt, written by the asks hook `claude-code/hooks/asks.ps1`.
- **a kind**: what the hook names a prompt by: the tool, the program and its first sub-command, then `@` and the repository.
- **a verdict**: `ask` (the prompt happened), `yes` (granted for the session), `auto` (let through on a grant), `never` (asked every time by design), `refused` (a builder's call that would have prompted).
- **a proposal**: one of a rule in the lists, a sentence for the auto mode, a habit rule in the agent's thread page, or nothing because the kind must prompt.

## The folder layout

```text
asks/
└── SKILL.md    the header and the steps of a run; nothing to run, no script
```

## The flow

```text
/asks ─▶ every local/logs/asks-*.log ─▶ one row a kind ─▶ why it prompted ─▶ one proposal a kind ─▶ the owner's word
```

1. **the logs ─▶ one row a kind**: the logs of every machine read; per kind the counts of each verdict, the first and last time, one example call. An `auto` whose kind ends with `granted` (a pass's up-front grant) and a `refused` are counted apart.
2. **one row ─▶ why**: for a kind asked in more than one session: a rule missing, a chain or a pipe (the agent's habit), an interpreter or a download (right to prompt), or a doubt of the auto mode's classifier.
3. **why ─▶ a proposal**: a list rule written in the one shape that fires, with one line under it naming another call it would also let through, one the owner did not see in the log.
4. **the owner's word**: only then the lines are applied, the install run, and one line names the rules added.

## The API

- **the owner**: `/asks`, or "the asks".

```text
/asks, typed in Claude Code
powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- a log line: `time | verdict | folder | kind | the call`
- the rule shapes proposed: exact with no star (`PowerShell(Get-Location)`), or the tool, the call's first words, a space and one star last (`PowerShell(cargo test *)`)
- where a proposal goes: `permissions.allow` or `ask` of the owner's own file, `local/settings.own.json`, when the rule names his repositories, his scripts or his tools; of `claude-code/lists/settings.user.json` when it is a rule for every clone; a wording line in `autoMode.allow`, of his own file when it speaks of his own things, of the lists otherwise; a habit rule in `claude-code/skills/method/thread.md`
- never proposed: allowing an interpreter, a download, a force push, a history rewrite, a recursive delete, a write under a data folder, a key file
- a builder's refused call: its grant proposed for the next brief, or a reason it stays refused
- applied through `claude-code/install/sync-claude.ps1`, which prompts
- the skill's header: `disable-model-invocation: false`, so the agent may pick it
- the skill has no test of its own: the gate's method step checks its pages
