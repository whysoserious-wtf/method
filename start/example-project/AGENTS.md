# AGENTS.md

unitconv: a command-line unit converter in PowerShell, `cli/unitconv.ps1 12 km mi`. Read, in order:

0. **[status.yaml](status.yaml)**: the owner's table: per part, its stage and `edits: open | ask | locked`. The tool the agent runs in may enforce it on every edit, so a refusal there is the rule, not a glitch.
1. **[agents.yaml](agents.yaml)**: who builds what; find your row and do only what it says.
2. **[docs/dev_guide.md](docs/dev_guide.md)**: the layout, the hard rules, the gate.
3. **[docs/coding_conventions.md](docs/coding_conventions.md)**: the code standards (locked).
4. The part you work on: its `README.md`, `CONTRACT.md`, `VALIDATION.md`.

The hard rules, repeated because they are the ones that hurt:

- **Verify claims against the code** before stating or acting on them.
- **No commit on `main`.** An agent commits on an `agent/<task>` branch in its own worktree, once `scripts/verify.ps1` is green; `main` moves by the owner's merge.
- **Short comments, no history in them**: git keeps the history.
- **Everything the owner reads is short**: a contract is one line per promise, a validation one step per clause.
