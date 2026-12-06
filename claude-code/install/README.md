# install — the setup on a machine, from this repository

> written by the agent 2026-11-04 · reviewed by the owner: not yet

The scripts that put this repository's setup where Claude Code reads it, on a machine and in a project of the method, on Windows PowerShell 5.1, and their cases. The repository is the source; nothing is copied back. The disk keeper is the `/disk` skill's, in its own folder (`../skills/disk/scripts/disk.ps1`).

| Script | What it does |
|---|---|
| `sync-claude.ps1` | checks everything first, then writes: the settings lint (`../lists/check-settings.ps1`) on the lists as it writes them for the folder it runs from, the settings file found (the install's own, or someone's), each skill's place, each old command; then backs up `~/.claude/settings.json`, writes `../lists/settings.user.json` in its place with the placeholders written and the user's other keys carried, makes the skills user-level (every folder of `../skills/` holding its `SKILL.md` and its `CONTRACT.md`: `asks`, `disk`, `feedback`, `method`, `notes`), one junction each from `~/.claude/skills/<name>` to `../skills/<name>/`, removes an old pointer command of ours from `~/.claude/commands/` |
| `add-to-project.ps1` | adds Claude Code to a project of the method (`-Path <the project>`): `CLAUDE.md` pointing at `AGENTS.md`, `.claude/settings.json` with the edit guard wired before an edit and after it, copies of `../hooks/guard_edits.ps1` in `scripts/hooks/` and of the feedback reader in `scripts/`, the worktrees' line added to the project's ignore file; a preview first with `-Preview`; a file already there kept and named; a folder with no `status.yaml` refused; its last line `Claude Code added -> <folder>` |
| `test_install.ps1` | the install's cases, under `../../target/install-test/` only: the install from this repository and from a copy in a folder with a space, each `-To` a made-up user folder; broken lists installing nothing; someone's own settings, with and without the yes, then a second and a third run; a command and a folder of the user's own under a skill's name; a failure forced after a write; the preview; a file an earlier install wrote; then the step that adds Claude Code to a project, on projects the new project's command made |
| `walk_sample.ps1` | makes `../../target/install-walk/`, the user folder someone else would have, the same at each run, for the by-hand walk (`sync-claude.ps1 -To` that folder): settings of their own (two allow rules, a deny rule, a hook, `model`, `theme`, one `env` name, `disableAllHooks` true, a `defaultMode`), a command of their own (`commands/notes.md`), an old pointer of ours (`commands/disk.md`); it removes what an earlier run left there and nothing else (a junction on the way refuses, a junction inside is removed as a link); its last line is the folder |

Run, from any folder, the script of your clone wherever it is (forward slashes; the folder in double quotes when it holds a space):

```
powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/claude-code/install/sync-claude.ps1
```

Its switches:

| Switch | What it does |
|---|---|
| `-Preview` | prints each file and junction it would write, replace or remove (`would ... -> <path>`), and writes nothing |
| `-Replace` | the yes to replacing a settings file that is someone's own |
| `-To <folder>` | writes the settings and the junctions into that folder in place of `~/.claude` |
| `-FailAfter <n>` | the cases' switch: a failure forced after the n-th write, to see everything put back |

Nothing is edited first: the install's repository is the folder it runs from, any junction on the way followed, and the lists name it as `<METHOD>` (the user skills folder as `<USER_SKILLS>`), written with that folder before the lint and the copy (`../lists/placeholder.ps1`). The hooks are registered by that folder too, and the junctions point into it. `test_install.ps1` runs it from this repository and from a copy in a folder with a space, under `../../target/install-test/` (the gate's install step).

## Ours or someone's own

A settings file is the install's own when one of its hooks runs `claude-code/hooks/one_command.ps1`, or the same script in the method folder's hooks, where an older install found it: every install of this repository writes that hook, so a machine installed before goes through with no question. Any other file, or one that does not read as a JSON object, is someone's own: the install says what it found (`found: <n> rules (<a> allow, <k> ask, <d> deny), <h> hooks, other keys: ...`), what it would do, writes nothing, and ends on `nothing changed: the settings file is someone's own; run again with -Replace ...`. With `-Replace` it goes on.

- **The first copy.** The file found the first time it is someone's own is kept as `settings.json.before-method`, beside the settings file, to the byte. No later run writes or removes it; a first copy an older install kept as `settings.json.before-lorisse` is still read for the user's own keys. Every run's previous file is `settings.json.bak`.
- **What is carried.** Every top-level key but `permissions`, `autoMode` (the lists' rules in words) and `hooks` is carried as its text was. A key the lists hold too keeps the user's value when it is the user's (it is in the file found, or in the first copy), else the lists' value. In `env`, the names the lists hold are the install's own values and come from the lists, and so are their old names (`LORISSE_PUSH_REPOS`, `LORISSE_DATA_FOLDERS`, `LORISSE_DOC_HOSTS`), dropped; every other name is carried. One line `carried -> ...` names them.
- **What is not.** Each of these is named in one line, and the line after names the file it stays readable in (the first copy, or the `.bak` on a file of ours):
  - each rule and hook of the file found that the lists do not hold (`not carried, a rule of its own -> allow: ...`, `not carried, a hook of its own -> PreToolUse (Bash): ...`);
  - every other entry of its `permissions`, any name but `allow`, `ask` and `deny` (`defaultMode`, `additionalDirectories`, ...), its value cut at eighty characters (`not carried, a permissions entry of its own -> defaultMode: plan`); the found line lists their names too;
  - a key that switches the layer off: `disableAllHooks` set to `true`, the one settings key known to turn every hook off (`not carried, a key that switches the hooks off -> disableAllHooks: true (every hook of the layer would stop running)`). Set to `false`, it is carried as any key.

## Each skill's place, each old command

A skill's place in `~/.claude/skills/` is free, or a junction of ours (a link to a `claude-code/skills/<name>` folder, or an older install's `.claude/skills/<name>`, any clone's): it is made, or replaced. A folder, a file or another link under the skill's name refuses the install before anything is written (`refused -> <path>: a folder of its own under the skill's name /<name>; ...`). An old command `~/.claude/commands/<name>.md` is removed only when it holds a pointer of ours, by what it holds: the front matter, then the one line `Read <a .claude/commands/<name>.md> and follow it exactly.` (a second sentence allowed, the one an older pointer carried). Any other is kept and named (`kept, a command of its own -> <path> ...`).

## All or nothing

Every check runs before the first write. Each write is noted with what was there before it; a failure after the first write puts each file back to its bytes and each junction back to its target, one `put back -> <path>` line each, and ends on `nothing changed: the install failed after its first write; ...`. The last line of a run is `installed -> <the settings file> (the repository: <folder>)` or a line starting with `nothing changed`.

It always prompts (in the lists' ask list, `../lists/README.md`): it rewrites the agent's own permissions. Then reload the window once: the lists and the hooks are read at the start of a session.

Starting a new project on the method is not the install's: it is `../../start/new-project.ps1`, with its own three pages in `../../start/`. That command writes nothing of Claude Code; `add-to-project.ps1` adds it after.

What it promises: `CONTRACT.md`. How each promise is checked: `VALIDATION.md`.
