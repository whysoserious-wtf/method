# hooks — the guards Claude Code runs around every tool call

> written by Lorisse 2026-11-10 · reviewed by the owner: 2026-12-08, to rework

Four hooks Claude Code runs around a tool call: one before a shell command, one before a file edit, one before a read by Read, Grep or Glob, one on a permission prompt. Claude Code calls them, wired by the lists (`claude-code/lists/settings.user.json`) or by the plugin's `hooks.json`; the agent never calls them itself. Beside them sit the grant of a pass's asks up front and a script to ask the hooks by hand.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **the shell hook**: `one_command.ps1`, which reads a Bash or PowerShell call before it runs: one command per call, git judged by its verb, the key files and the layer's own files out of the shell's reach.
- **the edit guard**: `guard_edits.ps1`, which applies the `edits` column of `status.yaml` to every Edit and Write.
- **the read hook**: `guard_reads.ps1`, which asks before a Read, a Grep or a Glob reaches one of the owner's data folders.
- **reaching a data folder**: a path that is the folder, under it, a folder that holds it, or a wildcard that can be one of those, read as text from the call's folder; a path written elsewhere whose real place, junctions followed, is one of those reaches it too. A path under an open folder of a data folder reaches only that open folder.
- **the asks hook**: `asks.ps1`, which logs each permission prompt under its kind and lets a kind already said yes to pass for the session.
- **a kind**: what a prompt is remembered by: the tool, the program and its first sub-command, then `@` and the repository (`PowerShell git push @ method`); for an edit, the tool and the repository or the part's row.
- **a marker**: a small file under `%LOCALAPPDATA%\method-grants\` that holds a yes or a grant for one session.
- **a builder**: a call Claude Code sends with `agent_type` set to `builder` or `permission_mode` set to `dontAsk`; where a hook would ask, it refuses instead.
- **the own file**: `settings.own.json` in the repository's `local/`, the owner's own rules; the hooks read his data folders, the folders he opens inside them (`METHOD_DATA_OPEN`), the repositories he may push and his documentation hosts there before the lists.

## The folder layout

```text
hooks/
├── repo_root.ps1      finds the repository from the hook's own folder; dot-sourced first by every hook
├── data_folders.ps1   the data folders, the own file's values, what a path reaches of them, the scripts the lists run, whether a call is a builder's; dot-sourced
├── one_command.ps1    the shell hook, before a shell call; -Lib loads its functions only
├── guard_edits.ps1    the edit guard, before an edit; with -Grant, after it, writes the row's marker
├── guard_reads.ps1    the read hook, before a Read, a Grep or a Glob
├── asks.ps1           the asks hook, on a prompt; with -Grant, after the call, records the yes
├── grant.ps1          writes a pass's grants up front
├── hooks.json         the plugin's wiring of the hooks
├── ask_hooks.ps1      asks the real hooks by hand, over a sample it makes under target/ask-hooks/
└── test_hooks.ps1     the cases, over a made-up folder under %TEMP%
```

## The flow

```text
a shell call ─▶ one_command.ps1 ─┐
an edit ──────▶ guard_edits.ps1 ─┤
a read ───────▶ guard_reads.ps1 ─┴─▶ refused · silent (the lists decide) · ask
ask ─▶ asks.ps1 ─▶ one log line ─▶ a marker of that kind? let through : the prompt
the call ran ─▶ asks.ps1 -Grant, guard_edits.ps1 -Grant ─▶ a marker for the session
grant.ps1 -Kinds ─▶ the same markers, before a pass starts
```

1. **a shell call ─▶ one_command.ps1**: the line is read as its own shell reads it, then judged in order: a second command, a key file, a redirect or a shell write into a protected place, a reading program that writes, a recursive delete of a root, a run of `grant.ps1`, then git by its verb; last, a call still let through or left to the lists asks when one of its words reaches a data folder or it runs in one. Anything else is left to the lists.
2. **an edit ─▶ guard_edits.ps1**: every `status.yaml` above the file is read and the strictest row wins. Under a `locked` row the file is computed as it would be after the call, and only a new run-log row or a new wish passes, as an ask.
3. **a read ─▶ guard_reads.ps1**: the paths the call reads (Read's file, Grep's and Glob's folder or the call's own, an absolute glob, Glob's pattern) are compared with the data folders; one that reaches one asks, anything else is silent. A builder is refused instead, under an open folder too.
3. **ask ─▶ asks.ps1**: the kind is named and one line written to `local/logs/asks-<machine>.log`; a marker of that kind, a script from a pass's worktree (`worktree`) or a read of a documentation host (`docs`) passes as `auto`. A builder's call that would prompt is refused, logged `refused`.
4. **the call ran ─▶ -Grant**: the call is the one that prompted, so the owner said yes; the marker is written for the rest of the session.
5. **grant.ps1 ─▶ the markers**: the kinds a brief announced, written on the owner's yes at the launch; a never-kind, a fetch and a `locked` row are refused there.

## The API

- **Claude Code**: `one_command.ps1`, `guard_edits.ps1` and `guard_reads.ps1` on PreToolUse, `asks.ps1` on PermissionRequest, `asks.ps1 -Grant` and `guard_edits.ps1 -Grant` on PostToolUse.
- **the agent, on the owner's yes at a pass's launch**: `grant.ps1 -Kinds`, `-Session`.
- **the owner**: `ask_hooks.ps1`, `-Line "<text>"`, `-Edit <path>`; at its prompt, `read <path>` hands a Read to the read hook.
- **the settings lint and the cases**: `one_command.ps1 -Lib`, `Get-DataFolders`, `Get-ListedScripts`, `Get-OwnEnvValue`, `Get-OwnRuleWords` (the lint puts its own two in their place, so it reads the own file it is given, never the machine's); the shell hook's `$script:HookFolders` and `$script:HookOpen`, which the lint sets to the everyday list's made-up data folder.
- **the install and the skills**: `repo_root.ps1` (`Get-HookRepo`, `Get-SkillRepo`); `add-to-project.ps1` copies `guard_edits.ps1` into a project.

```text
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/hooks/ask_hooks.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/hooks/test_hooks.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- the markers: `asks\<session>-<kind>` for a yes to a prompt, `edits-<repo>\<session>-<row>` for an ask row, `additions-<repo>\<session>-<row>` for the additions under a lock, `scripts\<session>` for the scripts the lists run, all under `%LOCALAPPDATA%\method-grants\`; the folder deleted by the owner, every kind asks again
- the wiring: a timeout of 15 seconds for the shell hook, the edit guard and the read hook, 10 for the asks hook; the three hooks before a call with `"onFailure": "block"`
- a path compared with a data folder: as text, never asked of the disk under a data folder (`Get-DataPathReach` in `data_folders.ps1`); a stream suffix and trailing dots taken off a name, an 8.3 short name read as a wildcard of its six letters, `\\?\` and a drive's `\\host\C$` read as the drive; any other network path asks, no folder compared with it; the real place (`Resolve-RealPath`) asked of the disk only for a path that reaches no data folder as written
- the shell's words read as paths (`Get-DataShellReach` in `one_command.ps1`): a value after `-Name:`, `--name=` or `X=` read alone; a quoted word with no slash, drive, `.`, `..` or `~` taken as text; a word holding a variable the hook does not resolve taken as no path; in PowerShell a slash and one letter alone (cmd's switch) a folder of that name at the root of the current drive, in Bash the drive itself; the listings and searches that read the call's folder with no path given: `ls`, `dir`, `gci`, `Get-ChildItem`, `tree`, `find`, `rg`, `grep`, `egrep`, `fgrep`, `findstr`, `Select-String`, `sls`, `du`
- git in an open folder of a data folder: a read there (`git status`) asks, as any git call there other than `add` or `commit` with a path inside it (C-5.15 makes it a data folder's call): it reads the data folder's repository
- the everyday list's data folder: `data | <path>` and `open | <path>` lines of `claude-code/lists/everyday_calls.txt`, folders of text only, outside the repository so that no call naming the repository holds it
- the read hook's time on a read outside every data folder, twenty runs through its real entry on the owner's machine, as `test_hooks.ps1` prints it: a median of 951 ms, the fastest 936 ms, the slowest 1,010 ms, most of it the start of Windows PowerShell; the open folders are read only when a path reaches a data folder
- a hook that cannot judge: one line on the error stream, then exit 2, which blocks the call
- a path that cannot be reached (`Test-PathQuiet` in `one_command.ps1`): an `IOException` of `Test-Path`, as a network-looking word throws on a machine joined to a network, reads as no such path; any other failure is thrown again, and the call is refused
- git's options: one list per verb in `one_command.ps1` (`$GitOptionSpecs`), each option written whole; an everyday option missing from it costs a prompt, and is added there
- the never-kinds: the pattern `$never` in `asks.ps1`, and `Get-NeverReason` of the shell hook; the calls asked every time: `Get-OnceReason` of the shell hook, read by the asks hook and `grant.ps1`
- the `worktree` clause compares only the file called: a helper it loads from the worktree is not compared
- the documentation hosts: `env.METHOD_DOC_HOSTS` of the lists, `;` between them
- the own file's values: `env` of `settings.own.json` in the `local/` of the hooks' repository, a name read only when its value is a text; the file missing, not JSON or not naming it, the lists' value as before; the lists themselves missing or unreadable, the safe side as before whatever the own file says; the own file there while its reader is missing, no push repository and no documentation host
- the own file's allow rules: read with the lists' for the scripts they let run (C-4.8, C-6.12); the file unreadable, every script file asked, as when the lists are
- the own file's prompt never granted (C-4.11): the pattern `settings\.own\.json` in `$never`
- the builder's sentence: `$BuilderSentence` in `data_folders.ps1`; the builder's subagent type: `.claude/agents/builder.md`
- `ask_hooks.ps1`'s sample: the repository `garden` (rows `done` locked, `review` ask, `draft` open), `orchard`, the data folder `diary`, the hooks copied to `hooks-home` with the sample's lists (`Read`, `Grep` and `Glob` allowed by their bare names, as the real lists do), the markers in the sample's `grants`; its forms `edit`, `write`, `read`, `log`, `wish`, `tick`, `yes`, `cd`, `bash`, `powershell`, `?`
