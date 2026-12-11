# lists — contract

> written by Lorisse 2026-10-24 · reviewed by the owner: not yet

## 1. Role

The user-level allow / ask / deny lists every machine installs, and the lint that refuses a settings file which would weaken the guards before the install puts it in place. The lint is one script, `check-settings.ps1`, run by the install before it writes anything. A lint is a script that reads a file and reports what is wrong with it before the file is used: this one reads the settings file.

## 2. Does and does not

Does:
- keeps the one file the lists come from, `settings.user.json`: the allow, ask and deny lists, the lines that wire the four hooks, and the sentences the auto mode reads
- lints them before every install

Does not:
- install anything → `claude-code/install`
- enforce an edit state or log a prompt → `claude-code/hooks`
- reach the network, download, schedule anything, or change a file → nobody, by decision: the lint only reads

## 3. Depends on

Windows PowerShell 5.1; the asks hook's never list and the shell hook's decision (`claude-code/hooks`); the repository's table. Nothing else.

## 4. The settings lint

The lists are the guard, and the lint guards the guard. Before the install writes the settings file onto the machine, it checks, on the file as written, that the file is valid JSON, the two shells carry the same asks and denies, the four hooks it names exist and those that run before a call block on their own failure, the kinds the asks hook never grants are named in the lists too, the data folders named once, every shell rule is written in the one form that matches, every script a rule allows exists, no allow rule opens a wide door, the layer's own files are under `ask` rows, the calls of a normal session still get the verdict they should, and no file of `local/` but two is tracked. A finding stops the install. The clauses: valid JSON (C-4.1), the two shells' twins (C-4.2), the hooks wired (C-4.3), the never-kinds and the data folders (C-4.4), what the lint prints (C-4.5), the install and the grant always asked (C-4.6), the prefix form (C-4.7), every allowed script on disk (C-4.8), no wide door (C-4.9), the layer's own rows (C-4.10), the everyday calls (C-4.11), a clone in any folder (C-4.12), no allow rule that installs (C-4.13), the walk's own lists (C-4.14), every deny rule in the form that fires (C-4.15), nothing of `local/` tracked (C-4.16).

- **C-4.1** A file that is not valid JSON is one finding.
- **C-4.2** Every `Bash(...)` line of the ask list has its exact `PowerShell(...)` twin; every `Bash(rm -rf ...)` deny has a `PowerShell(Remove-Item ...)` deny; a missing twin is a finding.
- **C-4.3** The four hooks are wired (the asks hook on the prompt event and with its grant switch after a tool, the shell hook before a shell call of either tool, the edit hook before an edit, the read hook before a read by Read, Grep or Glob), the three that run before a call block on their own failure or timeout, and each hook file named exists; otherwise a finding.
- **C-4.4** Each kind the asks hook never grants (`claude-code/hooks/CONTRACT.md` C-5.4) is named both in the hook's list and in the ask, deny or hard-deny lists, but a git call given a configuration, which the shell hook asks for itself; a kind missing on either side is a finding. The data folders are named once, in `env.METHOD_DATA_FOLDERS` (folders separated by `;`, an empty value naming none), and the hook reads them there, its pattern holding no folder's name: the value absent, the hook not reading it, or a folder of it named in neither the deny nor the hard-deny list is a finding. An open folder of `env.METHOD_DATA_OPEN` (`claude-code/hooks/CONTRACT.md` C-5.15) needs no deny rule and no sentence of its own; one that lies in no data folder is a finding naming it.
- **C-4.5** With no finding, one line `settings: N checks green` and exit 0 (the line ends with how many scripts were passed under a repository not on this machine, when there are some); with findings, one line each and exit 1.
- **C-4.6** The ask list names `claude-code/install/sync-claude.ps1` and `claude-code/hooks/grant.ps1` (each by its forward-slash call in the repository's folder as the install writes it, C-4.12, in the prefix form of C-4.7) on both shells, so the install of the agent's own permissions and a grant ahead of a pass always prompt; a missing shell is a finding.
- **C-4.7** Every `Bash(...)` and `PowerShell(...)` rule of the allow and ask lists is in the prefix form: either no star (an exact match), or one star, its last character, after a space (`Tool(command prefix *)`). A star glued to a word (`.ps1*`) or in the middle (`-File C:/software/*/scripts/*`) never fires, so the rule is a finding naming it.
- **C-4.8** Every `.ps1` an allow rule names after `-File`, in double quotes or not, exists on disk; a path in the user-level skills folder is looked for in the repository's skill folder its junction points to when its first folder is a skill of this repository, and where it stands when it is a skill of the owner's own. A path under another repository's folder that is not on this machine (`C:/software/<repo>/` absent) is passed and counted in the green line; a missing script anywhere else is a finding naming the rule.
- **C-4.9** No allow rule opens a wide door: none whose program is an interpreter, a shell, a writing command, a loop over a pipe or `git` (the shell hook judges git by what it does), none for `cargo` or `npm` whole, and no `powershell` rule other than one script by its forward-slash path, in double quotes or not; such a rule is a finding naming it. What stays allowed reads, lists, searches, compares, counts, formats, builds and tests (`cargo build`, `test`, `clippy`, `fmt`, `doc`, `check`, `npm run build`), or runs a script the list names.
- **C-4.10** The table of the repository holds a row whose `edits` is `ask` (or `locked`) for the hooks' folder, for the lists' folder and for the table itself; a missing one is a finding.
- **C-4.11** Every call of the everyday list (at least sixty: the calls the agent and a builder make in a normal session) gets the verdict the list gives it, `allow`, `ask` or `refuse`, from the rules matched as Claude Code matches them (deny, then ask, then allow; any segment of a pipe for a deny or an ask, every segment for an allow; a star any text, a trailing ` *` the bare command too) together with the shell hook's own decision; a difference is a finding naming the call, and a list under sixty calls is one. They are judged on the lists alone: a rule or a value of the owner's own is his choice, held by the other checks.
- **C-4.12** A clone in any folder works with no line edited. The lists and the everyday calls name the repository only as `<METHOD>` and the user-level skills folder only as `<USER_SKILLS>`; the install writes both with the folder it runs from and the skills folder it makes its junctions in (`placeholder.ps1`: each in the slash style written around it, backslashes after a backslash, the Git Bash form `/c/...` after a slash, forward slashes else; a word of a shell text in double quotes when its folder holds a space). The lint checks the file as written for the folders it is given (by default its own repository and `~/.claude/skills`), so every clause above holds on what lands on the machine. A finding each: the source naming its repository's folder in any spelling; an allow rule naming a skill's script in the repository's skill folder without its twin in the user-level skills folder, or the other way round (a skill's tests aside); a script under `claude-code/skills/` naming `grant.ps1` or `sync-claude.ps1`, since a script there that ran one would be a way around the owner's yes.
- **C-4.13** No allow rule installs: `npm ci`, `cmake --build` and `code --install-extension` are ask rules on both shells, and an allow rule that lets one of them run is a finding. A pass can be granted them at its launch, on the owner's yes.
- **C-4.14** The walk has lists of its own. One script of this folder, named in the README, makes under `target/` a copy of what the lint reads, green as it is, and three more copies with one thing wrong each: a file that does not parse, an ask rule written for one shell only, a wide allow rule. They are the same at each run. Every by-hand step runs the lint on one of them, so a walk never changes the real lists; the gate runs the lint on each and checks the finding it names.
- **C-4.15** A rule of the deny list is exact or ends with a space and a star, as a rule that allows or asks; the lint is red on any other.
- **C-4.16** No file under `local/` is tracked by git but its README and the logs' placeholder: the lint is red on any other.

## 5. Behaviour

| Situation | Reaction |
|---|---|
| `asks.ps1` missing | the lint reports its list missing |
| the shell hook or the everyday list missing | one finding |
| no data folder of the owner's | `env.METHOD_DATA_FOLDERS` empty, `""`: no finding, nothing is a data folder |
| a call of the everyday list in this repository's own folders | read against the checkout the lint runs in, so a worktree's table decides for its own copy |
| a script's path written another way than in full with forward slashes (backslashes, a relative path) | no rule matches it: the call asks, it is never let through |
| the repository in a folder whose name holds a space | its rules and calls written in double quotes, linted as written |
| the user-level skills folder not made yet (a first install) | a script named there is looked for in the repository's skill folder |

## 6. Wanted, not promised yet

- the twin check on the allow list: not built because the two allow lists differ on purpose (Bash has the Unix reads, PowerShell its cmdlets), so a missing twin there is normal, not a finding. It waits for the day it would have caught something.
