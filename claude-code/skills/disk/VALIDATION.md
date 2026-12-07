# skill disk — validation

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

This part is validated two ways:

- **By the gate**: the disk's cases (`scripts/test_disk.ps1`, the gate's disk step), over made-up repositories and cargo folders: what a prune measures and frees, the cargo registry left while a pass is working, the branches and worktrees. Promise by promise, it is in the table at the end.
- **By hand**: the steps below. H-1 and H-2 run the script in a terminal at the repository root, on a sample; H-3 is the run in a real session, on this PC's disk, as the skill is used.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in about a quarter of an hour.

## The script, on a sample

- [ ] **H-1** The report alone: the table of the folders, the line of what a prune would free, the branches and worktrees.
  It proves C-4.1, C-4.5 and C-5.1: looking costs nothing, and every folder a prune would delete is on the table first.
  - Waits on: a sample under `target/disk-test/`, made by one script, the same at each run: a repository with a merged branch and its clean worktree, a worktree of a branch not merged, one with an unsaved file, a branch with no commit of its own, a stale worktree entry; a cargo folder with a registry and git checkouts of known sizes.
- [ ] **H-2** A prune on the sample frees what the line said and leaves what a pass needs.
  It proves C-4.2, C-4.5, C-5.2, C-5.3 and C-5.5: a merged pass's branch and worktree go without a hand-typed git command, and what is left is named with its reason.
  - Waits on: the sample of H-1.

## In a real session

- [ ] **H-3** `/disk` then `/disk prune` on this PC.
  It proves C-4.1 to C-4.4: a prune frees what comes back on its own and keeps what is long to bring back. It is the one step that needs a session of Claude Code, and the one that prunes your real disk: it is how the skill is used.
  1. In a Claude Code session, type `/disk`.
     - See: the script's two tables as it prints them, one row a folder with its size and what a prune does to it, the line `prune would free about` and a size, then one line a repository.
  2. Type `/disk prune`.
     - See: a permission prompt naming `prune.ps1`. Say yes.
     - See: the tables again, then the `Pruning...` lines and one line saying what was freed.
  3. Look at your user folder.
     - See: `.rustup` and `.cargo\bin` there, and the `node_modules` of each repository.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow what you run; this table follows the contract.

The kinds: **output**, what it prints; **writes**, what it changes in a repository.

| Clause | Automated (count · kind) | By hand |
|---|---|---|
| C-4.1 | — | H-1, H-3 |
| C-4.2 | — | H-2, H-3 |
| C-4.3 | — | H-3 |
| C-4.4 | — | H-3 |
| C-4.5 | 3 cases · output and writes (the removed worktree's build folder in its row; the space freed equal to the line, with a pass working and without) | H-1, H-2 |
| C-4.6 | 2 cases · output and writes (the line naming the working worktree; the registry kept with a pass working, "hard" too); the registry gone without one: the last case of C-4.5 | — |
| C-4.7 | 5 cases · output (another set of repositories refused, another cargo folder refused, a test folder left by `..` refused; nothing measured; the remover refusing a set of repositories and a cargo folder outside the test's the same way, nothing removed) | — |
| C-4.8 | 5 cases · input, in the gate's method step (this folder's `scripts/repo_root.ps1` finds the repository directly, through a junction and from the plugin's `skills/`, none from a folder in neither layout; the pages name no drive-letter folder) | — |
| C-4.9 | 2 cases · input and output (a copy of the skill in a made-up repository: no list, its own repository walked alone, no build folder; a list marking two repositories disk and one not: both walked with it, their build folders measured, the third left out) | — |
| C-4.10 | 3 cases · writes and output (the report given every argument it takes, `-Prune` and `-Hard` among them: every folder, file, branch and worktree entry still there, one line naming the remover, no prune printed; the same with `-Prune` where no pass is working: the cargo folder untouched); the remover in the ask list on both shells and in no allow rule: the settings lint, `claude-code/lists/VALIDATION.md`; a yes to it never remembered: `claude-code/hooks/VALIDATION.md`, C-5.13 | — |
| C-5.1 | 6 cases · output (the merged branches, the worktrees, the stale entry, the one line, the fresh branch; nothing removed) | H-1 |
| C-5.2 | 1 case · writes (the merged branch deleted, the unmerged one left) | H-2 |
| C-5.3 | 3 cases · writes (the clean worktree gone, the one with an unsaved file kept, the stale entry cleared) | H-2 |
| C-5.4 | 3 cases · writes (the default branch, the fresh branch and worktree, the other repository kept; "hard" changes nothing) | — |
| C-5.5 | 1 case · output (the end line's counts and reasons) | H-2 |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
