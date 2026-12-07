# skill disk — contract

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

## 1. Role

The command `/disk`: what the builds weigh on this PC, the merged branches and leftover worktrees of the repositories, and what is safe pruned on the owner's word, on Windows.

## 2. Does and does not

Does:
- shows the table of the folders that grow, as the script prints it
- shows, per repository, the merged branches and the worktrees besides the main one
- says before a prune what it would free, and prunes on "prune", every `target/` too on "hard", and says what was freed
- leaves what a working pass needs to build

Does not:
- remove the packages, the toolchains or anything of the data folder → nobody, by decision: they take long to bring back
- touch a remote branch or push → nobody, by decision: a prune is local
- pick itself → nobody, by decision: it runs only when the owner types `/disk`
- clean up anything the tables do not list → nobody, by decision: what is pruned is shown first

## 3. Depends on

Windows PowerShell 5.1, git, Claude Code's skills. Its own scripts, in this folder.

## 4. The disk

We want the disk kept free without ever losing what takes long to bring back. The clauses: the table alone (C-4.1), what "prune" and "hard" remove (C-4.2), what is never removed (C-4.3), what was freed (C-4.4), what a prune would free (C-4.5), a worktree left keeps the shared caches (C-4.6), the tests' ways in (C-4.7), a clone in any folder (C-4.8), the repositories measured (C-4.9), the report apart from the removing (C-4.10).

- **C-4.1** `/disk` alone prints the table, one row per folder with its size and what a prune does to it, and removes nothing.
- **C-4.2** "prune" removes only the folders the table marks Prune; "hard" adds every `target/`.
- **C-4.3** `node_modules`, `.rustup`, `.cargo\bin` and the data folder are never removed.
- **C-4.4** After a prune, one line says what was freed.
- **C-4.5** Every folder a prune deletes is in the table with its size, the build folders of the worktrees it removes among them, and one line says what a prune would free; on the same folders the prune then frees that amount.
- **C-4.6** While a repository has a worktree a prune leaves, the shared cargo registry and git checkouts are not pruned, "hard" or not, and one line names the worktree.
- **C-4.7** The script's two ways in for its tests (another set of repositories, another cargo folder) take only the default folders or a folder under a test's made-up root (`target/disk-test/`), the path resolved first; any other folder is refused with one line, and nothing is measured or pruned.
- **C-4.8** `/disk` works from a clone in any folder, installed by the install script or as a plugin: no path is edited.
- **C-4.9** `/disk` measures this repository and the other repositories the owner lists for it in `me/repositories.txt` (one folder a line, marked `disk`). With no list it measures this repository only.
- **C-4.10** The report removes nothing. Removing is a script of its own that the lists ask for at every run; the skill pre-approves the report only.

## 5. Branches and worktrees

We want the branches and worktrees of merged passes gone, without ever losing a commit or an unsaved file. The clauses: what is listed (C-5.1), the safe delete of a branch (C-5.2), a worktree removed only merged and clean (C-5.3), what is never deleted (C-5.4), what a prune leaves, named (C-5.5).

- **C-5.1** `/disk` lists, per repository, the local branches merged into the default branch, the worktrees besides the main one (branch, merged or not, clean or with unsaved files) and the worktree entries whose folder is gone; a repository with none of these is one line of counts.
- **C-5.2** "prune" deletes a merged branch only with the safe delete, which refuses a branch not merged.
- **C-5.3** "prune" removes a worktree only when its branch is merged and it holds no unsaved file, and clears the entries whose folder is gone.
- **C-5.4** The default branch, the branch checked out, a branch with no commit of its own yet and every remote branch are never deleted; "hard" changes nothing here.
- **C-5.5** Each branch or worktree a prune leaves is named with its reason in one line, and one last line counts what went and what was left, by reason.

## 6. Behaviour

| Situation | Reaction |
|---|---|
| a folder of the table missing | its row shows 0 GB |
| a prune with "hard" | the next build is a full one, about three minutes on this PC |
| a branch not merged | listed as left, not merged; the branch stays |
| a worktree with unsaved files | listed as left, unsaved files; the folder and its branch stay |
| a pass just launched, its branch at the tip of the default branch | listed with no commit of its own; never pruned |
| a pass working in a worktree of any repository | its worktree is left, and the cargo registry with it: its next build needs no download; the main checkout's incremental cache is still pruned |

## 7. Wanted, not promised yet

none
