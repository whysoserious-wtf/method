---
name: disk
description: "The disk keeper: what the builds weigh, the merged branches and leftover worktrees, and prune what is safe"
disable-model-invocation: true
allowed-tools:
  - Bash(powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/disk.ps1" *)
  - PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/disk.ps1" *)
---
> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

Run `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/disk.ps1"`
and show both tables as they come, nothing added. The report removes nothing, whatever its
arguments; it is the one call this skill pre-approves.
If the owner wrote "prune", run the remover,
`powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/prune.ps1"`:
the lists ask for it at every run, and the owner's yes to that prompt is the word; "hard" adds
`-Hard` (every target/ removed, the next build is a full one, about three minutes on this PC).
Never prune `node_modules`, `.rustup` or `.cargo\bin`; never touch the data folder. Say in one
line what was freed.
The first table ends on the line `prune would free about <n> GB`: show it as it comes.
While a pass is working in a worktree, a prune leaves the cargo registry; the line says where.
The second table lists, per repository, the branches merged into the default branch, the
worktrees besides the main one and the stale worktree entries. "prune" also deletes the merged
branches (the safe delete) and the clean worktrees of a merged branch; the rest is named and left.
