---
name: asks
description: "Read the asks log, group the prompts by kind, propose the rules; also run when the owner says 'the asks'"
disable-model-invocation: false
---
> written by Lorisse 2026-11-10 · reviewed by the owner: not yet

Typed as `/asks`, or picked by the agent when the owner says "the asks": the same run.

The asks keeper. The hook `claude-code/hooks/asks.ps1` writes one line per permission prompt to
`local/logs/asks-<machine>.log` of the agent's repository: `time | verdict | folder | kind | the call`,
the verdict being `ask` (the prompt happened), `yes` (the owner said yes, the kind is granted
for the session), `auto` (let through on that grant), `never` (prompted every time by design), `refused` (a builder's call that would have
prompted: refused to it, the owner saw nothing; count those apart, each is a command a
brief did not foresee: propose its grant in the next brief, or say why it stays refused).
A shell kind ends with `@ <repository>`; an `auto` whose kind ends with `granted`
was let through on a pass's up-front grant (`grant.ps1`): count those apart.

1. Read every `local/logs/asks-*.log` (both machines). Group by kind; count the verdicts; keep the
   first and last time, and one example call per kind.
2. For each kind asked more than once across sessions, say why it prompted: a rule missing in
   `claude-code/lists/settings.user.json`, a chain or a pipe (the agent's habit), an interpreter or a
   download (right to prompt), a doubt of the auto-mode classifier (a wording line missing in
   `autoMode.allow`).
3. Propose, per kind, one of: a line in `permissions.allow` or `ask`, in the owner's own file
   `local/settings.own.json` when the rule names his repositories, his scripts or his tools (the
   file is his: propose the line, he writes it), in `claude-code/lists/settings.user.json` when it
   is a rule for every clone; a wording line in `autoMode.allow`, in the same file as a rule would go; a habit rule in
   `claude-code/skills/method/thread.md` (the way to write the call so it matches); nothing, because it
   must prompt. Never propose allowing an interpreter, a download, a force push, a history
   rewrite, a recursive delete, a write under a data folder, a key file.
   A list rule is written in the one shape that fires, never another: exact, with no star
   (`PowerShell(Get-Location)`), or the tool, the call's first words, a space and one star last
   (`PowerShell(cargo test *)`); no star glued to a word (`verify.ps1*`), none in the middle of a
   path. Under each proposed rule, one line naming a call it would also let through that the
   owner did not see in the log (`Bash(cat *)` also lets `cat ~/notes/private.md` run), so the
   owner sees how wide the rule is before saying yes.
4. Show the table and the proposed lines in the reply. Apply only on the owner's word; then
   `claude-code/install/sync-claude.ps1`, and one line in the reply naming the rules added.
