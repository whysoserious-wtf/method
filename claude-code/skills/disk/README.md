# skill disk — how it is built

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

`/disk` shows what the builds weigh, one row per folder, then the merged branches and leftover worktrees of each repository, and prunes what is safe on the owner's word. This folder is the whole skill:

- `SKILL.md`: the header (its one allowed script, called in this folder, `${CLAUDE_SKILL_DIR}/scripts/`) and the run.
- `scripts/disk.ps1`: alone it reports, `-Prune` removes the safe folders, the merged branches (`git branch -d`) and the clean worktrees of a merged branch (`git worktree remove`, never `--force`), and prunes the stale worktree entries; `-Hard` adds every `target/`. The table measures every folder a prune deletes: the code folder's incremental cache, the worktrees a prune removes (their `target/` goes with them; one row per repository, with the count), the ones it leaves, the cargo registry and git checkouts; the line `prune would free about <n> GB` is the sum of what a prune removes, `-Hard`'s figure beside it when it differs. While any walked repository has a worktree the prune leaves, the cargo registry and git checkouts are left (a pass building there would have to download them again); `-Hard` does not change that. `-Repos` points it at given repositories, the code folder's build folders left out, and `-CargoHome` reads the registry from another folder: the test's way in; by default it reads the code folder, the agent's repository and `~/.cargo`.
- `scripts/repo_root.ps1`: how a script finds the repository this skill belongs to, from its own folder: the folder resolved to its real place first (the install's junction `~/.claude/skills/disk` followed to its target), then the folder above `claude-code/skills/disk/scripts`, or above `skills/` when it sits at a folder's root. So a clone in any folder runs with no line edited. The same file sits in `/open`'s folder; the open's cases check both.
- `scripts/test_disk.ps1` builds made-up repositories under `target/disk-test/` and checks the report and the prune on them; the gate runs it.

It runs only when typed: it removes folders on a word, so the agent never picks it itself.
