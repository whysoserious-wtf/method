# install — the setup on a machine and in a project, from this repository

> written by Lorisse 2026-11-04 · reviewed by the owner: not yet

The scripts that put this repository's Claude Code setup where Claude Code reads it, on Windows PowerShell 5.1: the user's settings and the skills on a machine, and the edit guard in a project of the method. The repository is the source; nothing is copied back. The owner runs the install once a machine; the agent adds Claude Code to a project.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **the lists**: `claude-code/lists/settings.user.json`, the rules and the hooks the install writes as the user's settings.
- **the placeholders**: `<METHOD>` and `<USER_SKILLS>` in the lists, written with the clone's folder and the user skills folder before anything is checked.
- **someone's own settings**: a settings file none of whose hooks runs the shell hook; it is replaced only with `-Replace`.
- **the first copy**: the settings found the first time they were someone's own, kept beside them to the byte.
- **a junction**: the link from the user skills folder's `<name>` to this repository's skill folder, one a skill.
- **a project of the method**: a folder holding a `status.yaml`; `add-to-project.ps1` adds Claude Code to it.

## The folder layout

```text
install/
├── sync-claude.ps1      the install: the lint, every check, then the settings and the junctions
├── add-to-project.ps1   adds Claude Code to a project of the method
├── walk_sample.ps1      makes target/install-walk/, the user folder of the by-hand walk
└── test_install.ps1     the cases, under target/install-test/ only
```

## The flow

```text
the lists ─▶ placeholder.ps1 ─▶ check-settings.ps1 ─▶ the checks ─▶ the writes ─▶ installed
                                                                   └─ a failure ─▶ put back ─▶ nothing changed
a project ─▶ add-to-project.ps1 ─▶ CLAUDE.md, .claude/settings.json, the copies under scripts/, .gitignore
```

1. **the lists ─▶ check-settings.ps1**: the placeholders are written with the folder the install runs from (any junction on the way followed), then the lint reads the file as it will land; a finding installs nothing.
2. **the checks**: the settings file found (the install's own, or someone's), each skill's place (free, or a junction of ours), each old pointer command; any stop ends the run before the first write.
3. **the writes**: the file found backed up, and kept as the first copy the first time it is someone's; the lists written in its place with the user's other keys carried; one junction a skill; an old pointer of ours removed.
4. **a failure ─▶ put back**: each write is noted with what was there before it; a failure after the first write puts each file and junction back, one `put back -> <path>` line each.
5. **a project ─▶ add-to-project.ps1**: each piece taken from this repository as it stands at the run; a file already there is kept and named.

## The API

- **the owner, once a machine**: `sync-claude.ps1`, `-Preview`, `-Replace`.
- **the agent, in a project of the method**: `add-to-project.ps1 -Path <the project>`, `-Preview`.
- **the cases and the walk**: `sync-claude.ps1 -To <folder>`, `-FailAfter <n>`; `walk_sample.ps1`.

```text
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/sync-claude.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/test_install.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- the install's own settings: a file one of whose hooks runs `one_command.ps1` under the `hooks` folder of `claude-code` or of `method`, where an older install found it
- the copies: every run's previous file as `settings.json.bak`; the first copy as `settings.json.before-method`; an older first copy, `settings.json.before-lorisse`, still read for the user's keys
- never carried: the keys `permissions`, `autoMode` and `hooks`; in `env` the lists' names and their old names (`LORISSE_PUSH_REPOS`, `LORISSE_DATA_FOLDERS`, `LORISSE_DOC_HOSTS`), which take the lists' values; `disableAllHooks` set to `true`, named and dropped (set to `false`, carried)
- a permissions entry not carried: named with its value cut at eighty characters
- the skills installed: each folder of `claude-code/skills/` holding a `SKILL.md` and a `CONTRACT.md`
- a junction of ours: a link to a `claude-code/skills/<name>` folder, or to an older install's `.claude/skills/<name>`, of any clone
- an old pointer of ours: a command `<name>.md` in the user's commands folder holding the front matter, then the one line `Read <the command> and follow it exactly.`
- the lines printed: `found: ...`, `carried -> ...`, `not carried, ... -> ...`, `kept, a command of its own -> ...`, `refused -> ...`, `junction -> ...`, and `would ... -> ...` in the preview; the last line `installed -> <the settings file> (the repository: <folder>)`, or one starting `nothing changed`
- the project's pieces: `CLAUDE.md` of two lines pointing at `AGENTS.md`; the edit guard wired before and after an edit in `.claude/settings.json`; its copy in the project's `scripts/hooks/` and the feedback reader's in its `scripts/`; the worktrees' folder added to `.gitignore`; the last line `Claude Code added -> <folder>`
- the walk's user folder: settings of their own (two allow rules, a deny rule, a hook, `model`, `theme`, one `env` name, `disableAllHooks` true, a `defaultMode`), a command of their own `notes.md`, an old pointer of ours `disk.md`
- the install sits in the lists' ask list on both shells, so every run prompts
