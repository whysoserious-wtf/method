# install — validation

> written by the agent 2026-10-24 · reviewed by the owner: not yet

Human file; format: `../../method/contract_spec.md`.


This part is validated two ways:

- **By the gate**: the install's cases (`claude-code/install/test_install.ps1`), each in a folder made for it under `target/`, never in a user's profile. Promise by promise, it is in the table at the end.
- **By hand**: the steps below, in a terminal at the repository root. H-1 to H-5 install into a sample user folder, the one someone else would have, the same at each run; they never touch your settings. H-6 alone is the real install.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in about a quarter of an hour.
2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/walk_sample.ps1`.
   - See: the path of the sample, the folder `target/install-walk`. It holds settings of someone's own, a command of theirs, `notes.md`, and an old pointer of ours, `disk.md`.

## On someone else's machine

- [ ] **H-1** Settings that are someone's own are never replaced unasked.
  It proves C-4.6 and C-4.7: a person who tries the kit keeps their setup until they say yes, and knows before that what they would lose.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/sync-claude.ps1 -To target/install-walk`.
     - See: `the settings file is someone's own`, then a line `found:` with its rules, its hook and its other keys, then a line `would do:`.
  2. Read the lines that start with `not carried`.
     - See: one for the key that switches the hooks off, `disableAllHooks: true`; one for `defaultMode: acceptEdits`; one a rule of theirs, `Bash(npm test *)` the first; one for their hook.
  3. Read the last line.
     - See: `nothing changed: the settings file is someone's own; run again with -Replace to replace it (-Preview shows each write first)`.
- [ ] **H-2** The preview says each write and makes none.
  It proves C-4.9: the install can be read before it is trusted.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/sync-claude.ps1 -To target/install-walk -Preview`.
     - See: lines that start with `would`: `would back up`, `would keep the first copy`, `would carry -> model, theme, env (SAMPLE_TOOL_HOME)`, `would replace`, a `would make the junction` for each skill, `would remove the old pointer`.
  2. Read the last line.
     - See: `nothing changed (preview)`.
- [ ] **H-3** A failure half-way leaves the machine as it was.
  It proves C-4.8: an install that stops never leaves half a setup behind.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/sync-claude.ps1 -To target/install-walk -Replace -FailAfter 1`.
     - See: `backed up ->`, then `failed: a failure forced after write 1 (-FailAfter)`, then `put back ->` with the same file.
  2. Read the last line.
     - See: `nothing changed: the install failed after its first write; every file and junction is back as it was`.
- [ ] **H-4** With the yes, the install goes in and their first file is kept.
  It proves C-4.2, C-4.3 and C-4.7: what was theirs is carried or kept readable, their own command stays, and only a pointer of ours is removed.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/sync-claude.ps1 -To target/install-walk -Replace`.
     - See: `kept, a command of its own ->` with `notes.md`; `first copy ->` with `settings.json.before-lorisse`; `carried -> model, theme, env (SAMPLE_TOOL_HOME)`; a `junction ->` line for each skill; `removed the old pointer ->` with `disk.md`.
  2. Read the last line.
     - See: `installed ->` with the sample's `settings.json` and this repository's folder.
  3. Open `target/install-walk/settings.json.before-lorisse` as text.
     - See: their settings as they were: `Bash(npm test *)`, `disableAllHooks`, `acceptEdits`.
  4. Open `target/install-walk/settings.json` as text.
     - See: their `model` and `theme`, and under `hooks` the commands of `claude-code/hooks`.
- [ ] **H-5** A second run asks nothing and leaves the first copy alone.
  It proves C-4.6: once installed, the file is ours and a run asks nothing. That the copy of what was theirs keeps its bytes is the gate's to check.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/sync-claude.ps1 -To target/install-walk`.
     - See: `backed up ->`, `carried ->`, the `junction ->` lines, and the last line `installed ->`.
  2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/walk_sample.ps1`.
     - See: the path of the sample: it is new again.

## The real install

- [ ] **H-6** One command sets this machine up from the repository.
  It proves C-4.5. It is the one step that writes your real settings: it is how the install is used.
  1. In your own terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/sync-claude.ps1`.
     - See: `backed up ->`, then a `junction ->` line for each skill.
  2. Read the last line.
     - See: `installed ->` with your `settings.json` and the folder of this clone.

## A new project

- [ ] **H-7** A new project follows the method from its first minute.
  It proves C-6.1 and C-6.2: without it, a new repository lives outside the method until someone notices.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/new-project.ps1 -Path target/install-walk/new-project -Name sample`.
     - See: one `wrote ->` line a file, and its last line, `project ready ->` with the folder.
  2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File target/install-walk/new-project/scripts/verify.ps1`.
     - See: its last line, `green`.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow what you run; this table follows the contract.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | 15 cases · input (broken lists, a skill's rule cut, the data folders' value cut: the install fails, the lint says why, nothing written) | — |
| C-4.2 | 4 cases · writes (someone's own file kept as the first copy to the byte, the same bytes after a second and a third run; a file of ours makes no first copy, its old bytes in the `.bak`) | H-4 |
| C-4.3 | 7 cases · output (the five junctions point to the folder the install ran from; a command of the user's own under a skill's name kept to the byte and named, one holding a pointer and more kept; a pointer of ours, in its two forms, removed and named) | H-4 |
| C-4.5 | 20 cases · output (run from this repository and from a copy in a folder with a space: the settings name that folder everywhere, no placeholder left) | H-6 |
| C-4.6 | 9 cases · refused (someone's own settings with no yes: the install stops, nothing written, the counts and the other keys said, what it would do said, the last line naming the switch; with the yes it goes through; a second and a third run, and a file an earlier install wrote, go through with no question) | H-1, H-5 |
| C-4.7 | 20 cases · writes (the file written reads as JSON; the user's other keys carried as they were, after the yes and after a second and a third run, which name nothing of the lists' own as not carried; the install's own environment values from the lists; the user's rules and hooks not carried, each named; the lists' rules and the junctions in place; a file of ours takes the lists' values; the other entries of their permissions and a `disableAllHooks` set to true not carried, named in the found line, the preview and the run, a long value shortened, readable in the first copy; set to false, carried with no line) | H-1, H-4 |
| C-4.8 | 10 cases · refused (a folder of the user's own under a skill's name: refused, nothing written, the last line nothing changed; a failure forced after the first write, after some, after the last: every file and junction back to the byte, the last line nothing changed; in an empty user folder, nothing left) | H-3 |
| C-4.9 | 4 cases · output (the preview writes nothing; it prints the backup, the first copy, the carried keys and the settings, each junction, the folder and the pointer; it says the yes is still needed and ends on nothing changed) | H-2 |
| C-4.10 | 7 cases · writes (the sample the same files and bytes at two runs, its last line the folder; its settings hold the two allow rules, the deny rule, the hook, model, theme, one env name, `disableAllHooks` true and a default mode; the install finds it someone's own, the switch and the default mode named, the command of their own kept and the pointer of ours removed; its folder a junction to another: refused, nothing removed there) | every step but H-6 |
| C-6.1 | 12 cases · writes (an empty folder: the table, the three pages, the dev guide, the copies, the edit guard wired, the gate, each in its place; six refusals: no name, a name that is no folder name, no folder) | H-7 |
| C-6.2 | 3 cases · output (the new project's own gate run right after: green; its copies check says every copy the same) | H-7 |
| C-6.3 | 4 cases · output (the table's header the method's, the row's revision the method's current one; the three pages hold the name and the templates' sections; the templates and the revision read when the command runs) | — |
| C-6.4 | 4 cases · writes (a second run changes no byte and names each file kept; a folder with a table of its own: the table kept to the byte, the missing pieces added) | — |
| C-6.5 | 3 cases · output (the preview names each file and writes none) | — |
| C-6.6 | 3 cases · writes (nothing outside the folder; no commit, no remote; a folder not under git made a git folder) | — |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
