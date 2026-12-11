# install — contract

> written by Lorisse 2026-10-24 · reviewed by the owner: 2026-12-08, ok

## 1. Role

The scripts that make this repository the source of the owner's Claude Code setup on a Windows machine, wherever it is cloned: they install the user-level settings and the skills.

## 2. Does and does not

Does:
- installs what the repository holds, never the other way round
- runs the settings lint before every install
- adds Claude Code to a project of the method, by a step of its own

Does not:
- start a new project on the method → `start`
- hold the disk keeper → the `/disk` skill (`claude-code/skills/disk`)
- edit a rule → the owner: a rule of every clone in `claude-code/lists/settings.user.json`, a rule of his own in his `settings.own.json` under `local/`
- judge the settings → `lists` (the lint)
- reach the network, download, schedule anything, or run after it ends → nobody, by decision: an install only copies what the repository holds

## 3. Depends on

Windows PowerShell 5.1; `lists` (the settings and their lint). Nothing else.

## 4. The install

We want one command that puts the repository's settings in place, and nothing in place when they are wrong. The clauses: a lint finding (C-4.1), the files kept (C-4.2), the skills made user-level (C-4.3), a clone in any folder (C-4.5), someone's own settings (C-4.6), what is carried (C-4.7), all or nothing (C-4.8), the preview (C-4.9), the walk's own user folder (C-4.10), Claude Code added to a project (C-4.11), a file of the project kept (C-4.12), the owner's own rules merged (C-4.13), his rules held to the lint (C-4.14), adopting what a machine has (C-4.15), his sentences for the auto mode (C-4.16).

- **C-4.1** When the settings fail the lint, nothing is installed and the message says so.
- **C-4.2** The settings file a run replaces is kept beside the new one with the suffix `.bak`. The file found at the first install, the one this install did not write, is kept too under a name of its own, and no later run overwrites or removes it.
- **C-4.3** The five skills `/method`, `/feedback`, `/notes`, `/asks` and `/disk` are made user-level, each a junction in the user's skills folder to this repository's skill folder, so a change in the repository is the skill at once; an old pointer command of the same name in the user's commands folder is removed only when it is one an install of ours wrote; a command of the user's own under that name is kept and named in one line.
- **C-4.5** A clone in any folder installs with no line edited: the install's repository is the folder it runs from, found from its own place with every junction on the way followed; it writes the lists' placeholders with that folder and with the user skills folder it makes its junctions in (`claude-code/lists/CONTRACT.md` C-4.12), lints the file as written, writes that file and no other, and makes each junction to that folder's skill. Given `-To <folder>`, it writes the settings and the junctions into that folder in place of the user's own.
- **C-4.6** Settings this install did not write are never replaced unasked. On a machine whose settings file is someone's own, the install stops first: it says what it found there (how many rules, how many hooks, which other keys) and what it would do, writes nothing, and goes on only when run again with the switch that says yes.
- **C-4.7** What is not the install's stays. Every top-level key of the user's file other than the permissions, the auto-mode lists, the hooks and the install's own environment values is carried into the new file as it was. Not carried, each named in one line: the user's own rules and hooks; every other entry of their permissions (the default mode, the additional folders, any other); and a key that would switch the layer off (one that disables every hook). They stay readable in the first copy (C-4.2), theirs to adopt into their own file (C-4.15).
- **C-4.8** All or nothing. Everything is checked before the first write: the lint, each junction's place (free, or a junction of ours; a folder of the user's own under a skill's name refuses the install). A failure after the first write puts every file and junction back as it was, and the last line says which it is: installed, or nothing changed.
- **C-4.9** Given the preview switch, it prints each file and junction it would write, replace or remove, and writes nothing.
- **C-4.10** The walk has a user folder of its own. One script of this folder, named in the README, makes under `target/` the folder someone else would have: settings of their own (rules, a hook, other keys, one that disables every hook), a command of their own under a skill's name, an old pointer of ours, the same at each run. Every by-hand step installs into it, so a walk never touches the real settings.
- **C-4.11** The agent adds Claude Code to a project of the method with one command: `CLAUDE.md` pointing at `AGENTS.md`, the hooks wired in `.claude/settings.json`, the edit guard and the feedback reader under `scripts/`, the worktrees' folder ignored by git.
- **C-4.12** Run on a project that already holds one of these files, the command keeps it and names it.
- **C-4.13** The owner's own rules live in one file of the clone that git never tracks, `local/settings.own.json`. The install merges them into the lists before the lint and writes the whole; the preview names each entry it carries.
- **C-4.14** A rule of the owner's own is held to the lint as a rule of the lists is: a finding names the rule, and nothing is installed.
- **C-4.15** Asked to adopt, the install writes into that file every rule of the settings found that the lists do not hold, and his data folders, `METHOD_DATA_OPEN`, push repositories and documentation hosts, each named; it changes no settings.
- **C-4.16** The owner's own sentences for the auto mode are carried as his rules are: added after the lists', named in the preview, adopted on the same word.

## 5. Behaviour

| Situation | Reaction |
|---|---|
| the settings fail the lint | the install stops before touching the user's file |
| the repository in a folder whose name holds a space | its hooks' commands and its rules written in double quotes |
| the machine's settings file is someone's own, no yes given | what was found and what would be done, nothing written |
| a folder of the user's own under a skill's name | refused before anything is written, the folder named |
| a failure half-way | every file and junction back as it was, the last line `nothing changed` |
| run from a second clone | the settings and the junctions follow that clone; run from the first again, they come back |

## 6. Wanted, not promised yet

- one command that takes the install away: the first copy put back, the junctions it made removed
