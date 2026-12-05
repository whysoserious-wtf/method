# install — the setup on a machine, from this repository

> written by the agent 2026-11-04 · reviewed by the owner: not yet

Two scripts that put this repository's setup where Claude Code reads it, on Windows PowerShell 5.1, and their cases. The repository is the source; nothing is copied back. The disk keeper is the `/disk` skill's, in its own folder (`../skills/disk/scripts/disk.ps1`).

| Script | What it does |
|---|---|
| `sync-claude.ps1` | checks everything first, then writes: the settings lint (`../lists/check-settings.ps1`) on the lists as it writes them for the folder it runs from, the settings file found (the install's own, or someone's), each skill's place, each old command; then backs up `~/.claude/settings.json`, writes `../lists/settings.user.json` in its place with the placeholders written and the user's other keys carried, makes the skills user-level (every folder of `../skills/` holding its `SKILL.md` and its `CONTRACT.md`: `asks`, `disk`, `feedback`, `notes`, `open`), one junction each from `~/.claude/skills/<name>` to `../skills/<name>/`, removes an old pointer command of ours from `~/.claude/commands/` |
| `test_install.ps1` | the install's cases, under `../../target/install-test/` only: the install from this repository and from a copy in a folder with a space, each `-To` a made-up user folder; broken lists installing nothing; someone's own settings, with and without the yes, then a second and a third run; a command and a folder of the user's own under a skill's name; a failure forced after a write; the preview; a file an earlier install wrote |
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

Nothing is edited first: the install's repository is the folder it runs from, any junction on the way followed, and the lists name it as `<LORISSE>` (the user skills folder as `<USER_SKILLS>`), written with that folder before the lint and the copy (`../lists/placeholder.ps1`). The hooks are registered by that folder too, and the junctions point into it. `test_install.ps1` runs it from this repository and from a copy in a folder with a space, under `../../target/install-test/` (the gate's step 11).

## Ours or someone's own

A settings file is the install's own when one of its hooks runs `claude-code/hooks/one_command.ps1`, or the same script in the method folder's hooks, where an older install found it: every install of this repository writes that hook, so a machine installed before goes through with no question. Any other file, or one that does not read as a JSON object, is someone's own: the install says what it found (`found: <n> rules (<a> allow, <k> ask, <d> deny), <h> hooks, other keys: ...`), what it would do, writes nothing, and ends on `nothing changed: the settings file is someone's own; run again with -Replace ...`. With `-Replace` it goes on.

- **The first copy.** The file found the first time it is someone's own is kept as `settings.json.before-lorisse`, beside the settings file, to the byte. No later run writes or removes it. Every run's previous file is `settings.json.bak`.
- **What is carried.** Every top-level key but `permissions`, `autoMode` (the lists' rules in words) and `hooks` is carried as its text was. A key the lists hold too keeps the user's value when it is the user's (it is in the file found, or in the first copy), else the lists' value. In `env`, the names the lists hold are the install's own values and come from the lists; every other name is carried. One line `carried -> ...` names them.
- **What is not.** Each of these is named in one line, and the line after names the file it stays readable in (the first copy, or the `.bak` on a file of ours):
  - each rule and hook of the file found that the lists do not hold (`not carried, a rule of its own -> allow: ...`, `not carried, a hook of its own -> PreToolUse (Bash): ...`);
  - every other entry of its `permissions`, any name but `allow`, `ask` and `deny` (`defaultMode`, `additionalDirectories`, ...), its value cut at eighty characters (`not carried, a permissions entry of its own -> defaultMode: plan`); the found line lists their names too;
  - a key that switches the layer off: `disableAllHooks` set to `true`, the one settings key known to turn every hook off (`not carried, a key that switches the hooks off -> disableAllHooks: true (every hook of the layer would stop running)`). Set to `false`, it is carried as any key.

## Each skill's place, each old command

A skill's place in `~/.claude/skills/` is free, or a junction of ours (a link to a `claude-code/skills/<name>` folder, or an older install's `.claude/skills/<name>`, any clone's): it is made, or replaced. A folder, a file or another link under the skill's name refuses the install before anything is written (`refused -> <path>: a folder of its own under the skill's name /<name>; ...`). An old command `~/.claude/commands/<name>.md` is removed only when it holds a pointer of ours, by what it holds: the front matter, then the one line `Read <a .claude/commands/<name>.md> and follow it exactly.` (a second sentence allowed, the one an older pointer carried). Any other is kept and named (`kept, a command of its own -> <path> ...`).

## All or nothing

Every check runs before the first write. Each write is noted with what was there before it; a failure after the first write puts each file back to its bytes and each junction back to its target, one `put back -> <path>` line each, and ends on `nothing changed: the install failed after its first write; ...`. The last line of a run is `installed -> <the settings file> (the repository: <folder>)` or a line starting with `nothing changed`.

It always prompts (in the lists' ask list, `../lists/README.md`): it rewrites the agent's own permissions. Then reload the window once: the lists and the hooks are read at the start of a session.

## A new project

`new-project.ps1 -Path <folder> -Name <name>` makes a folder a project on the method, each piece where `../../method/README.md` ("In a project") puts it, taken from this repository at the moment it runs, so a project always starts on the method as it stands:

| In the project | What it is |
|---|---|
| `status.yaml` | the comment lines of `../../method/status_header.yaml`, and one row for the root named `<name>`: stage design, edits open, `path: .`, the `revision:` line of `../../method/README.md`, the day |
| `README.md`, `CONTRACT.md`, `VALIDATION.md` | the three templates of `../../method/contract_spec.md`, read from that page, the name in place of `<part>`; the review line left as the template has it, for its writer to fill |
| `CLAUDE.md` | the dev guide: what to read first, the method and its revision, the review line and the notes, the gate, a pass on its own branch in its own worktree, nothing pushed without the owner's word |
| `docs/contract_spec.md`, `scripts/` | copies of the contract spec, of every file of `../../method/checks/`, and of the feedback reader; `comment_paths.txt` with no path yet |
| `scripts/hooks/guard_edits.ps1` | a copy of the edit guard, wired in the project's Claude Code settings before an edit and after it |
| `scripts/verify.ps1` | the gate, a copy of `project/verify.ps1`: the review report and its cases, the copies check, the comment rule, every script plain ASCII with a help block, every clause of a contract with its row; one marked place for the project's own checks; its last line `green` or `red` |
| `.gitignore`, `.gitattributes` | the build folder and the worktrees ignored; line endings by git |

A file already there is never replaced: `kept -> <file>`; each file written: `wrote -> <file>`; the last line `project ready -> <folder>`. A folder that is not a git folder of its own (none, or a folder inside another repository) is made one; no commit, no remote, nothing written outside the folder. `-Preview` prints `would write -> <file>` for each missing file and ends on `nothing written`. No folder, no name, or a name that is no folder name: one line `refused: ...; nothing written`.

The gate's review cases run from a copy under the project's `target/`: the review cases look for their root two folders above themselves, so run from `scripts/` they would write beside the project. The copies check compares with the method of the repository `LORISSE_REPO` names, else the default place `check_method.ps1` names; none found, the gate is red. `test_new_project.ps1` holds the cases, on made-up folders under `../../target/new-project-test/`, the project's own gate run there.

What it promises: `CONTRACT.md`. How each promise is checked: `VALIDATION.md`.
