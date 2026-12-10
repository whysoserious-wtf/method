# skill disk — what the builds weigh, and the safe ones pruned on a word

> written by Lorisse 2026-11-10 · reviewed by the owner: 2026-11-28, ok

`/disk`, typed by the owner in Claude Code, shows what the build folders weigh, one row a folder, then the merged branches and leftover worktrees of each repository, and on the owner's word removes what is safe. Only the owner calls it: the agent never picks it itself.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **the report**: `disk.ps1`'s two tables, the folders and what a prune would free, then the branches and worktrees; it removes nothing, whatever its arguments.
- **the remover**: `prune.ps1`, which runs the report, then removes what it marks safe and prints each thing removed.
- **a pass working**: a worktree the prune leaves (detached, not merged, no commit of its own yet, or unsaved files); while there is one, the cargo registry stays.
- **a stale entry**: a worktree git still lists whose folder is gone.
- **the repositories walked**: the one this skill belongs to, and those its `local/repositories.txt` marks `disk`, whose build folders are measured too.

## The folder layout

```text
disk/
├── SKILL.md               the header (the report, its one pre-approved call) and the run
└── scripts/
    ├── repo_root.ps1      finds the repository from the script's own folder, through the install's junction
    ├── disk.ps1           the report
    ├── prune.ps1          the remover; dot-sources disk.ps1 first
    └── test_disk.ps1      the cases, over made-up repositories under target/disk-test/
```

## The flow

```text
/disk ─▶ SKILL.md ─▶ disk.ps1 ─▶ the two tables, shown as they come
"prune" ─▶ prune.ps1 (a prompt every run) ─▶ disk.ps1 dot-sourced ─▶ the report reached its end? ─▶ removes
```

1. **SKILL.md ─▶ disk.ps1**: the header pre-approves the report, so it never prompts; its tables are shown with nothing added.
2. **disk.ps1 ─▶ the two tables**: every folder a prune deletes is measured, with what removes it; the line `prune would free about <n> GB` sums them, `-Hard`'s figure beside it when it differs; then, per repository, its merged branches, its other worktrees and its stale entries.
3. **prune.ps1 ─▶ disk.ps1**: the report runs in the remover's own scope and hands it its tables; it raises a flag on its last line only, so a way in refused, or any stop before that line, removes nothing.
4. **removes**: the incremental cache, the cargo registry and git checkouts unless a pass is working, the stale entries, the merged branches and the clean worktrees of a merged branch; with `-Hard`, every repository's `target/` too.

## The API

- **the owner**: `/disk`, then "prune" or "hard" in plain words.
- **the agent**: `disk.ps1`; on the owner's word `prune.ps1`, `-Hard`.
- **the cases**: `disk.ps1 -Repos <folder>,<folder> -CargoHome <folder>`, and the same for `prune.ps1`, each refused outside the test's made-up folders.

```text
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/disk.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/skills/disk/scripts/test_disk.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- the safe folders: each repository's `target/debug/incremental`; `registry/cache`, `registry/src` and `git/checkouts` of the cargo folder
- measured, never pruned: `node_modules` at a repository's root or one folder down, `~/.rustup`, `~/.cargo/bin`, the worktrees a prune leaves
- the default branch: `origin/HEAD`'s, else `main`, else `master`; a repository with none is named and left
- the branches: deleted with `git branch -d`; the worktrees with `git worktree remove`, never `--force`; the stale entries with `git worktree prune`; never a remote branch, never `-D`
- a branch at the very tip of the default branch: listed, never pruned (a pass just launched)
- the remover: in the lists' ask list on both shells and in no allow rule, and the asks hook remembers no yes to it, so each run prompts
- the ways in for the tests take the default folders or one under `target\disk-test` only
- `local/repositories.txt`: one folder a line, then ` | ` and its uses; without the file, this repository alone
- `repo_root.ps1`: the same file sits in `/method`'s scripts folder and beside the hooks
