# install — validation

> written by Lorisse 2026-10-24 · reviewed by the owner: not yet

This part is validated two ways:

- **By the gate**: the install's cases (`claude-code/install/test_install.ps1`), each in a folder made for it under `target/`, never in a user's profile. Promise by promise, it is in the table at the end.
- **By hand**: the steps below, in a terminal at the repository root. H-1 to H-5 and H-7 install into a sample user folder, the one someone else would have, the same at each run; they never touch your settings, nor your own rules. H-6 alone is the real install.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in about a quarter of an hour.
2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/walk_sample.ps1`.
   - See: the path of the sample, the folder `target/install-walk`. It holds settings of someone's own, a command of theirs, `notes.md`, and an old pointer of ours, `disk.md`.

## On someone else's machine

- [ ] **H-1** Settings that are someone's own are never replaced unasked.
  It proves C-4.6 and C-4.7: a person who tries the method keeps their setup until they say yes, and knows before that what they would lose.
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
     - See: `kept, a command of its own ->` with `notes.md`; `first copy ->` with `settings.json.before-method`; `carried -> model, theme, env (SAMPLE_TOOL_HOME)`; a `junction ->` line for each skill; `removed the old pointer ->` with `disk.md`.
  2. Read the last line.
     - See: `installed ->` with the sample's `settings.json` and this repository's folder.
  3. Open `target/install-walk/settings.json.before-method` as text.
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

## Rules of your own

- [ ] **H-7** Rules a machine already has are adopted, then installed with the lists.
  It proves C-4.13 and C-4.15: the rules someone keeps are named, kept in a file of their own that git never tracks, and land in the settings beside the lists'.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/walk_sample.ps1`.
     - See: the path of the sample, the folder `target/install-walk`.
  2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/sync-claude.ps1 -To target/install-walk -Own target/install-walk/settings.own.json -Adopt`.
     - See: `adopted -> allow: Bash(npm test *)`, `adopted -> allow: Bash(make *)`, `adopted -> deny: Read(./private/**)`, a line `not adopted` for `defaultMode`, and the last line `adopted ->` with `settings.own.json`, `(3 entries)` and `no settings changed`.
  3. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/sync-claude.ps1 -To target/install-walk -Own target/install-walk/settings.own.json -Replace`.
     - See: `own -> allow: Bash(npm test *)`, `own -> allow: Bash(make *)`, `own -> deny: Read(./private/**)`, then the last line `installed ->`.
  4. Open `target/install-walk/settings.json` as text.
     - See: at the end of the `allow` list, after the lists' own rules, `Bash(npm test *)` and `Bash(make *)`; at the end of the `deny` list, `Read(./private/**)`.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow what you run; this table follows the contract.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | 17 cases · input (broken lists, a skill's rule cut, the data folders' value cut, an open folder in no data folder: the install fails, the lint says why, nothing written) | — |
| C-4.2 | 4 cases · writes (someone's own file kept as the first copy to the byte, the same bytes after a second and a third run; a file of ours makes no first copy, its old bytes in the `.bak`) | H-4 |
| C-4.3 | 7 cases · output (the five junctions point to the folder the install ran from; a command of the user's own under a skill's name kept to the byte and named, one holding a pointer and more kept; a pointer of ours, in its two forms, removed and named) | H-4 |
| C-4.5 | 22 cases · output (run from this repository and from a copy in a folder with a space: the settings name that folder everywhere, the read hook's line among them, no placeholder left) | H-6 |
| C-4.6 | 9 cases · refused (someone's own settings with no yes: the install stops, nothing written, the counts and the other keys said, what it would do said, the last line naming the switch; with the yes it goes through; a second and a third run, and a file an earlier install wrote, go through with no question) | H-1, H-5 |
| C-4.7 | 20 cases · writes (the file written reads as JSON; the user's other keys carried as they were, after the yes and after a second and a third run, which name nothing of the lists' own as not carried; the install's own environment values from the lists; the user's rules and hooks not carried, each named; the lists' rules and the junctions in place; a file of ours takes the lists' values; the other entries of their permissions and a `disableAllHooks` set to true not carried, named in the found line, the preview and the run, a long value shortened, readable in the first copy; set to false, carried with no line) | H-1, H-4 |
| C-4.8 | 10 cases · refused (a folder of the user's own under a skill's name: refused, nothing written, the last line nothing changed; a failure forced after the first write, after some, after the last: every file and junction back to the byte, the last line nothing changed; in an empty user folder, nothing left) | H-3 |
| C-4.9 | 4 cases · output (the preview writes nothing; it prints the backup, the first copy, the carried keys and the settings, each junction, the folder and the pointer; it says the yes is still needed and ends on nothing changed) | H-2 |
| C-4.10 | 7 cases · writes (the sample the same files and bytes at two runs, its last line the folder; its settings hold the two allow rules, the deny rule, the hook, model, theme, one env name, `disableAllHooks` true and a default mode; the install finds it someone's own, the switch and the default mode named, the command of their own kept and the pointer of ours removed; its folder a junction to another: refused, nothing removed there) | every step but H-6 |
| C-4.11 | 7 cases · writes (on a project the new project's command made, in a folder with a space: one line a file written, `CLAUDE.md` two lines pointing at `AGENTS.md`, the edit guard wired before an edit and after it, the guard and the feedback reader the same bytes as this repository's, the worktrees' line added to the project's ignore file; the preview writes nothing; a folder with no table refused, nothing written) | — |
| C-4.12 | 2 cases · writes (a second run keeps each file, names it and changes no byte; a `CLAUDE.md` of the project's own kept to the byte and named, the other files written) | — |
| C-4.13 | 13 cases · writes (no own file: one line says so, the settings the lists alone to the byte; an own file: the preview writes nothing, names each entry carried, a long one cut at eighty characters, and each thing left out with why: a rule the lists hold, a rule twice, its hooks, another key, another permissions entry; installed with the lint green on the whole: his rules after the lists' own in his order, none twice, a placeholder written, his ask and deny rules last, his env values, the three names his, no hook or other key of his; a file that does not parse: one line naming it, nothing installed; the walk's adopted rules installed and in the settings) | H-7 |
| C-4.14 | 4 cases · refused (a rule of his the lint refuses: the finding names it as his, nothing installed; the same after an adopt, the settings unchanged; an open folder of his in no data folder: named as his, nothing changed); writes (an open folder of his inside his data folder, no rule of its own: no finding, named and carried) | — |
| C-4.15 | 12 cases · writes (an open folder in someone's settings: named by the preview, nothing written, written into the own file by the run, named carried by the install's preview; the preview names each entry it would adopt, the one the lint would refuse named so, a non-text entry and another permissions entry named as not adopted, nothing written; the run writes each entry into the own file, the settings unchanged, the last line naming the file, the count and the lint's refusal; a second run adopts nothing twice, the file the same bytes; the file one entry a line, a refused one removable by hand, then installed; the walk's sample adopted into the file given, the clone's `local/` untouched) | H-7 |
| C-4.16 | 11 cases · writes (an own file's sentences: the preview names each with its list, a long one cut at eighty characters, and leaves out with why a sentence the lists hold, one twice, another key of the auto mode; installed, each after the lists' own in its list, none twice, no other key; a data folder of his named in no deny rule and no sentence, the lint red, nothing installed; named in a sentence of his, no finding, installed with it; adopted from someone's settings: the preview names each with its list, a non-text one and another key of the auto mode as not adopted, nothing written; the run writes them in their lists, the settings unchanged, the last line naming the count; a second run adopts nothing twice, the file the same bytes; then installed, each named and last in its list) | — |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
