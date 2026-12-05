# install — contract

> written by the agent 2026-10-24 · reviewed by the owner: not yet

Human file; format: `../../method/contract_spec.md`. The part is in `design`: ids may still change. Covers the install and the new project; the disk keeper is the `/disk` skill's, its script and its contract in that skill's folder (`../skills/disk/`). The settings lint the install runs first is `../lists/CONTRACT.md`.

## 1. Role

The scripts that make this repository the source of the owner's Claude Code setup on a Windows machine, wherever it is cloned: they install the user-level settings and the skills, and start a new project on the method.

## 2. Does and does not

- installs what the repository holds, never the other way round
- runs the settings lint before every install
- starts a new project on the method, in a folder the owner names

Does not:
- build a project's own checks into its gate (its build, its tests) → that project
- edit a rule → the owner, in `claude-code/lists/settings.user.json`
- judge the settings → `lists` (the lint)
- reach the network, download, schedule anything → nothing

## 3. Depends on

Windows PowerShell 5.1; `lists` (the settings and their lint). Nothing else.

## 4. The install

We want one command that puts the repository's settings in place, and nothing in place when they are wrong.

- **C-4.1** When the settings fail the lint, nothing is installed and the message says so.
- **C-4.2** The settings file a run replaces is kept beside the new one with the suffix `.bak`. The file found at the first install, the one this install did not write, is kept too under a name of its own, and no later run overwrites or removes it.
- **C-4.3** The five skills `/open`, `/feedback`, `/notes`, `/asks` and `/disk` are made user-level, each a junction in the user's skills folder to this repository's skill folder, so a change in the repository is the skill at once; an old pointer command of the same name in the user's commands folder is removed only when it is one an install of ours wrote; a command of the user's own under that name is kept and named in one line.
- **C-4.5** A clone in any folder installs with no line edited: the install's repository is the folder it runs from, found from its own place with every junction on the way followed; it writes the lists' placeholders with that folder and with the user skills folder it makes its junctions in (`claude-code/lists/CONTRACT.md` C-4.12), lints the file as written, writes that file and no other, and makes each junction to that folder's skill. Given `-To <folder>`, it writes the settings and the junctions into that folder in place of the user's own.
- **C-4.6** Settings this install did not write are never replaced unasked. On a machine whose settings file is someone's own, the install stops first: it says what it found there (how many rules, how many hooks, which other keys) and what it would do, writes nothing, and goes on only when run again with the switch that says yes.
- **C-4.7** What is not the install's stays. Every top-level key of the user's file other than the permissions, the auto-mode lists, the hooks and the install's own environment values is carried into the new file as it was. Not carried, each named in one line: the user's own rules and hooks; every other entry of their permissions (the default mode, the additional folders, any other); and a key that would switch the layer off (one that disables every hook). They stay readable in the first copy (C-4.2), theirs to add to the lists of their clone.
- **C-4.8** All or nothing. Everything is checked before the first write: the lint, each junction's place (free, or a junction of ours; a folder of the user's own under a skill's name refuses the install). A failure after the first write puts every file and junction back as it was, and the last line says which it is: installed, or nothing changed.
- **C-4.9** Given the preview switch, it prints each file and junction it would write, replace or remove, and writes nothing.
- **C-4.10** The walk has a user folder of its own. One script of this folder, named in the README, makes under `target/` the folder someone else would have: settings of their own (rules, a hook, other keys, one that disables every hook), a command of their own under a skill's name, an old pointer of ours, the same at each run. Every by-hand step installs into it, so a walk never touches the real settings.

## 6. A new project

We want a new repository to follow the method from its first minute: the table, the three pages and the gate are there before the first line of code.

- **C-6.1** Given a folder and a name, one command makes the folder a project that follows the method: its table with one row for the root, the root's three pages, its dev guide, the method's copies and a gate, each where `method/README.md`, "In a project", puts it.
- **C-6.2** Run right after, the new project's gate is green: every copy is the same as the method's, and every page carries its review line, not yet read.
- **C-6.3** The table carries the method's header and the row the method's current revision; the three pages follow the templates of the contract spec, the project's name in place.
- **C-6.4** A file that is already there is never replaced: it is kept, and named in one line. Run on a repository that has some of the pieces, the command adds the missing ones.
- **C-6.5** Given the preview switch, it prints each file it would write and writes none.
- **C-6.6** It writes nothing outside the folder, makes no commit and names no remote. A folder that is not under git is made a git folder.

## 7. Behaviour

| Situation | Reaction |
|---|---|
| a new project asked in a folder that already has a table | the table kept and named, the missing pieces added |
| a new project asked with no name, or a name that is no folder name | refused, nothing written, one sentence saying what is expected |
| the settings fail the lint | the install stops before touching the user's file |
| the repository in a folder whose name holds a space | its hooks' commands and its rules written in double quotes |
| the machine's settings file is someone's own, no yes given | what was found and what would be done, nothing written |
| a folder of the user's own under a skill's name | refused before anything is written, the folder named |
| a failure half-way | every file and junction back as it was, the last line `nothing changed` |
| run from a second clone | the settings and the junctions follow that clone; run from the first again, they come back |

## 8. Wanted, not promised yet

- one command that takes the install away: the first copy put back, the junctions it made removed

## 9. Non-goals

No script reaches the network or runs after it ends.
