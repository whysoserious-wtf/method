# lists — the rules every session runs under, and their lint

> written by Lorisse 2026-10-23 · reviewed by the owner: 2026-12-08, ok

The user-level lists of what runs, what asks and what is refused, kept as one file the install writes into the user's Claude Code settings on every machine, and the lint that reads that file before any install. The owner edits the lists; the install and the gate run the lint; Claude Code applies the lists to every tool call, the hooks beside them.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **a rule**: one line of the `allow`, `ask` or `deny` list: a tool and the start of a call, `Tool(prefix *)` with a space then one star last, or exact with no star.
- **a twin**: the same rule for the other shell; the Bash tool and the PowerShell tool are two tools, and a rule covers one.
- **the auto mode**: the `autoMode` lists, sentences in words a classifier reads a call against when no rule matched.
- **the placeholders**: `<METHOD>` and `<USER_SKILLS>`, the clone's folder and the user skills folder, written by the install.
- **the everyday calls**: the calls of a normal session, each with the verdict it must get: `allow`, `ask` or `refuse`.
- **the lint**: `check-settings.ps1`, which reads the lists as the install writes them and prints one line a finding.
- **the own file**: `settings.own.json` in the clone's `local/`, the owner's own rules, sentences for the auto mode and values, which git never tracks; the install merges it into the lists before the lint (`own.ps1`).
- **a skill of the owner's own**: a folder under the user skills folder that is no skill of this repository (none of `claude-code/skills/` holding a `SKILL.md` by its name); a rule may name its script where it stands.

## The folder layout

```text
lists/
├── settings.user.json          the lists: env, autoMode, hooks, then permissions allow, ask, deny
├── settings.example-rows.json  the rows a user adapts to their own projects, for their own file, each with what to adapt
├── placeholder.ps1             writes the placeholders as the install does; dot-sourced
├── own.ps1                     reads the own file and merges it into the lists, as the install and the lint do; dot-sourced
├── everyday_calls.txt          the calls of a normal session, one a line with its verdict
├── check-settings.ps1          the lint
├── walk_sample.ps1             makes target/lists-walk/, the copies the by-hand walk lints
└── test_settings.ps1           the cases of the walk's copies
```

## The flow

```text
settings.user.json ─▶ placeholder.ps1 ─▶ check-settings.ps1 ─▶ green ─▶ the install ─▶ the user's settings
a tool call ─▶ the shell hook ─▶ deny ─▶ ask ─▶ allow ─▶ no rule: the classifier
                    refused       refused  a prompt  runs     runs · a prompt · refused
```

1. **settings.user.json ─▶ check-settings.ps1**: the placeholders written for the folders given, the own file merged when the install gives it (`-OwnText`, or `-Own <file>` by hand), then every check on the file as it would land: the JSON, the twins, the hooks wired, the never-kinds and the data folders, the install and the grant asked, the prefix form, the scripts on disk (a skill of this repository's in its folder here, a skill of the owner's own where it stands), no wide door, no install allowed, the layer's rows, the everyday calls (judged on the lists alone, his file not merged in); last, nothing of `local/` tracked by git but its README and the logs' placeholder. A finding on a rule of the owner's own says it is his.
2. **green ─▶ the install**: a finding installs nothing (`claude-code/install`).
3. **a tool call ─▶ the shell hook**: it runs before the lists; its refusal blocks whatever they allow, and git is its to judge, never a rule's.
4. **deny ─▶ ask ─▶ allow**: Claude Code reads the lists in that order and the first that matches decides, whatever its specificity; a hook never loosens a deny or an ask.
5. **no rule ─▶ the classifier**: the call is read against the `autoMode` sentences: `allow` runs, `soft_deny` prompts, `hard_deny` refuses.

## The API

- **the owner**: edits `settings.user.json` for what every clone carries, and his own `settings.own.json` under `local/` for what is his (the rows of `settings.example-rows.json` adapted there), never the installed copy, then runs the install; a repository's own rules go in its own `.claude/settings.json`.
- **the install**: `check-settings.ps1 -Folder <the clone> -Skills <the user skills folder> [-OwnText <the own file's text>]`, `placeholder.ps1` (`Expand-ListsJson`), `own.ps1` (`Read-OwnSettings`, `Get-OwnEntries`, `Merge-OwnSettings`, `Add-OwnEntries`).
- **the gate**: `check-settings.ps1`, `test_settings.ps1`.
- **the hooks**: the `env` values and the allow rules, read by `data_folders.ps1`.
- **the skill /asks**: proposes the rules, applied on the owner's word.

```text
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/lists/check-settings.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/lists/test_settings.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- no `git` rule in any list: git is judged by what it does, by the shell hook, since a rule sees only the first words of `git -C <path> ...`
- a script's rule: its call with `-File` and its full forward-slash path, then ` *`, one rule on each shell; a skill's script named both in the repository's skill folder and in the user skills folder, plain and in double quotes
- asked on both shells and allowed nowhere: `sync-claude.ps1` and `grant.ps1` in three spellings (forward slashes, backslashes, relative), the disk skill's remover `prune.ps1` in each spelling of a skill's script, and the installs `npm ci`, `cmake --build`, `code --install-extension`
- the deny list's root deletes: the exact ones (`rm -rf /`, `rm -rf ~`, `rm -rf /c`) and those ending on a space and a star; any other spelling is the shell hook's
- the `env` values: `METHOD_PUSH_REPOS` set to the clone, `METHOD_DATA_FOLDERS` empty, no `METHOD_DOC_HOSTS`, no `METHOD_DATA_OPEN` (a folder inside a data folder where the agent may write, named by the owner in his own file)
- the placeholders' style: backslashes after a backslash, the Git Bash form `/c/...` after a slash, forward slashes else; a word whose folder holds a space put in double quotes
- an everyday call's line: `verdict | tool | folder | the call`; a line `data | <path>` or `open | <path>` names a made-up data folder or an open folder of it, folders of text only, which the shell hook judges every call of the list with (the lists ship with none): outside `<METHOD>`, so no call naming the repository holds it
- the hooks wired: four, the asks hook on the prompt event and with `-Grant` after a tool, the shell hook, the edit guard and the read hook before a call, the three before a call with `"onFailure": "block"`
- the walk's copies: `green` as it is, `not-json` with a comma right after the first `{`, `one-shell` with `PowerShell(node *)` taken out, `wide-rule` with `Bash(npm run *)` first in the allow list
- the layer's own rows of this repository's table: `hooks`, `lists` and `table`, each `edits: ask`
- this file keeps the generic rows only; the rows naming one person's projects, data folders and key files are in `settings.example-rows.json`, to adapt in the own file
- the own file in the lint: given, merged into every check but the everyday calls; those are judged on the lists alone, the shell hook's push repositories, data folders and documentation hosts the lists' too (the data folders the list's own `data` line when it has one), so an owner who chooses otherwise is never refused by them; the machine's own file never read, so the gate's lint is the same on every machine
- his sentences in the lint: merged into the lists' `autoMode` before any check, so a data folder named in a `hard_deny` sentence of his is named as in one of the lists'
- a skill's script under the user skills folder: read in the repository's skill folder when its first folder is a skill of this repository (a `SKILL.md` there), with its twin asked for; any other looked for on disk as written, with no twin
- a data folder's row in `settings.example-rows.json`: a `hard_deny` sentence, which leaves his reads alone; an `Edit` deny row beside it for one who wants a rule
- a finding on the owner's rule: the line ends with `(a rule of the owner's own, local/settings.own.json)`; an everyday call is never his to move, so no everyday finding names him
- nothing of `local/` tracked: `git ls-files -- local` in the lint's repository; git missing, or no repository: nothing to check
