# install — the setup on a machine and in a project, from this repository

> written by Lorisse 2026-11-04 · reviewed by the owner: 2026-12-08, ok

The scripts that put this repository's Claude Code setup where Claude Code reads it, on Windows PowerShell 5.1: the user's settings and the skills on a machine, and the edit guard in a project of the method. The repository is the source; nothing is copied back. The owner runs the install once a machine; the agent adds Claude Code to a project.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **the lists**: `claude-code/lists/settings.user.json`, the rules and the hooks the install writes as the user's settings.
- **the placeholders**: `<METHOD>` and `<USER_SKILLS>` in the lists, written with the clone's folder and the user skills folder before anything is checked.
- **the own file**: `settings.own.json` in the clone's `local/`, the owner's own rules (`permissions` allow, ask, deny), his sentences for the auto mode (`autoMode` allow, soft_deny, hard_deny) and his `env`, which git never tracks; merged into the lists by `claude-code/lists/own.ps1`.
- **adopting**: `-Adopt`, the rules and the auto mode's sentences of the settings found that the lists do not hold written into the own file; the install is another run.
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
the lists ─▶ placeholder.ps1 ─▶ + the own file ─▶ check-settings.ps1 ─▶ the checks ─▶ the writes ─▶ installed
                                                                                    └─ a failure ─▶ put back ─▶ nothing changed
the settings found ─▶ -Adopt ─▶ the own file (no settings changed)
a project ─▶ add-to-project.ps1 ─▶ CLAUDE.md, .claude/settings.json, the copies under scripts/, .gitignore
```

1. **the lists ─▶ check-settings.ps1**: the placeholders are written with the folder the install runs from (any junction on the way followed), the own file is merged in, each entry carried named (`own -> ...`), each left out named with why (`own, left out -> ...`), then the lint reads the whole as it will land; a finding installs nothing, one on a rule of the owner's says it is his. No own file: one line says so, and the lists go alone.
2. **the checks**: the settings file found (the install's own, or someone's), each skill's place (free, or a junction of ours), each old pointer command; any stop ends the run before the first write.
3. **the writes**: the file found backed up, and kept as the first copy the first time it is someone's; the lists written in its place with the user's other keys carried; one junction a skill; an old pointer of ours removed.
4. **a failure ─▶ put back**: each write is noted with what was there before it; a failure after the first write puts each file and junction back, one `put back -> <path>` line each.
5. **a project ─▶ add-to-project.ps1**: each piece taken from this repository as it stands at the run; a file already there is kept and named.
6. **the settings found ─▶ -Adopt**: every rule and every sentence of the auto mode the lists do not hold, and the three values the hooks read, when they differ from the lists', added to the own file, each named; an entry the lint would refuse is adopted all the same and named so, to be mended before the install.

## The API

- **the owner, once a machine**: `sync-claude.ps1 -Adopt` (with `-Preview` first), then `sync-claude.ps1`, `-Preview`, `-Replace`; his own rules edited in `settings.own.json` under `local/`.
- **the agent, in a project of the method**: `add-to-project.ps1 -Path <the project>`, `-Preview`.
- **the cases and the walk**: `sync-claude.ps1 -To <folder>`, `-Own <file>`, `-FailAfter <n>`; `walk_sample.ps1`.

```text
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/sync-claude.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/test_install.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- the install's own settings: a file one of whose hooks runs `one_command.ps1` under the `hooks` folder of `claude-code` or of `method`, where an older install found it
- the copies: every run's previous file as `settings.json.bak`; the first copy as `settings.json.before-method`
- never carried from the settings found: the keys `permissions`, `autoMode` and `hooks` (his own rules and sentences come through the own file); in `env` the lists' names, which take the lists' values (the own file's, for the three it sets); `disableAllHooks` set to `true`, named and dropped (set to `false`, carried)
- the own file: read from the clone's `local/`, or from the file `-Own` names (the cases' and the walk's, under `target/`, the hooks never reading it); its keys read: `permissions.allow`, `ask`, `deny`, `autoMode.allow`, `soft_deny`, `hard_deny` and `env`, any other named `own, left out ->` (another key under `autoMode` too); a non-text entry left out, named; an `env` name the lists set other than the three keeps the lists' value, named; a file that does not parse stops the run before the lint
- the merge: his entries added after the last of each list, one a line where the list is one a line, his rules first, then his sentences, then his `env`; an entry equal to one of the lists', or twice in his file, named and added once at most; the lists' text kept as it reads
- a sentence named: `own -> autoMode.<list>: <the sentence>`, the sentence cut at eighty characters (a rule's line is cut whole)
- adopting: from the settings file found (`settings.json` of the user folder), its `allow`, `ask` and `deny` entries and its `autoMode` `allow`, `soft_deny` and `hard_deny` sentences the lists' same list does not hold, another key under its `autoMode` named as not adopted, compared after the placeholders are written; a value of the three only when it differs from the lists' and the own file names none; written as found, with no placeholder put back; an own file missing made with empty lists; the lint run on the lists with the own file as it would stand, each finding naming an adopted entry printed beside it
- a permissions entry not carried: named with its value cut at eighty characters
- the skills installed: each folder of `claude-code/skills/` holding a `SKILL.md` and a `CONTRACT.md`
- a junction of ours: a link to a `claude-code/skills/<name>` folder, or to an older install's `.claude/skills/<name>`, of any clone
- an old pointer of ours: a command `<name>.md` in the user's commands folder holding the front matter, then the one line `Read <the command> and follow it exactly.`
- the lines printed: `own: none, no file ...`, `own -> ...`, `own, left out -> ...`, `found: ...`, `carried -> ...`, `not carried, ... -> ...`, `kept, a command of its own -> ...`, `refused -> ...`, `junction -> ...`, and `would ... -> ...` in the preview; the last line `installed -> <the settings file> (the repository: <folder>)`, or one starting `nothing changed`
- the project's pieces: `CLAUDE.md` of two lines pointing at `AGENTS.md`; the edit guard wired before and after an edit in `.claude/settings.json`; its copy in the project's `scripts/hooks/` and the feedback reader's in its `scripts/`; the worktrees' folder added to `.gitignore`; the last line `Claude Code added -> <folder>`
- the walk's user folder: settings of their own (two allow rules, a deny rule, a hook, `model`, `theme`, one `env` name, `disableAllHooks` true, a `defaultMode`), a command of their own `notes.md`, an old pointer of ours `disk.md`; its own file `target/install-walk/settings.own.json`, made by H-7 with `-Own` and gone at the sample's next run
- the cases from this repository: given an own file that is never there, so a clone's own rules never change a case; the copies under `target/` read their own `local/`
- the install sits in the lists' ask list on both shells, so every run prompts
