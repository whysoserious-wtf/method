# claude-code/hooks — contract

> written by the agent 2026-10-24 · reviewed by the owner: not yet

Human file; format: `../../method/contract_spec.md`. The part is in `design`: ids may still change.

## 1. Role

The three Claude Code hooks of the method, run by Claude Code around a tool call on the owner's Windows machines: one applies the owner's table to file edits, one records every permission prompt and remembers a yes, one judges a shell call before it runs. For an owner who wants fewer prompts and no fewer guards.

## 2. Does and does not

- answers, before an edit or a shell call runs, with a decision (refuse, ask, let through, or silence) and its reason
- judges git by what the call does, wherever its options sit, and keeps the key files and the layer's own files out of reach of the shell
- refuses whatever it cannot judge, never lets it through
- records every prompt, and lets a kind the owner already said yes to pass for the rest of the session
- never lets a builder prompt: what its pass was not granted is refused to it, with what to do

Does not:
- hold a rule list → `claude-code/lists/settings.user.json`, installed by `claude-code/install/sync-claude.ps1`
- loosen a deny, download anything, run after the call → nothing

## 3. Depends on

Windows PowerShell 5.1 and Claude Code's hook events; `repo_root.ps1` beside the hooks, the skills' helper; `data_folders.ps1` beside them, the reader of the data folders and of the scripts the lists name. Nothing else.

## 4. The edit hook

We want the owner's table (`status.yaml`, column `edits`) to be the law on every file change, with one prompt per row per session, not one per file.

- **C-4.1** A file under a row whose state is `locked` is refused, the refusal naming the row, save the two additions of C-4.7.
- **C-4.2** A file under a row `ask` prompts the first time in a session; after the owner's yes the same row is silent for the rest of that session.
- **C-4.3** A file under a row `open` or `auto`, under no row, or outside any repository that has a table, is silent.
- **C-4.4** Every table above the file is read, each by its own rows: in each, the row that applies is the one whose path is the longest prefix of the file's. The strictest answer wins (`locked` over `ask` over `open`), so a `status.yaml` written deeper in a repository can tighten what the tables above it say and never loosen it. The hook guards from any session, wherever it is rooted.
- **C-4.5** Input that is not JSON, an edit with no file, a table that cannot be read, or any failure of the hook refuses the edit with one line on the error stream; the edit never goes through unjudged.
- **C-4.6** The file is compared after its path is fully resolved (`..` resolved, capitals ignored); a path no row can be compared with (an 8.3 short name, a stream suffix, a device or network path) is refused, and so is a file in the folder of the grant markers.
- **C-4.7** Under a row `locked` two additions pass, and nothing else: new rows at the end of the run log's table in the part's `VALIDATION.md`, each with the table's number of cells, and new `- ` lines under "Wanted, not promised yet" in its `CONTRACT.md`, where a lone "none" may give its place to the first wish, the one line a lock lets go. The hook judges the file as it would be after the edit, line by line, never the edit's wording: every other line stays as it is, and no step's box is ticked. Such an addition is asked as an edit under an `ask` row is, a prompt the first time in a session and then silent for that row's additions. Any other change, any other file of the part, a tool other than Edit or Write, a file it cannot read or an edit that does not apply cleanly is refused, the refusal saying what would pass.
- **C-4.8** A script the lists let run without asking (a file an allow rule names by its path, in the user-level lists or in the repository's own) is asked as a file under an `ask` row is, whatever its own row says: a prompt at the first such edit in a session, one yes for them all in that session. Under a `locked` row it stays refused. Lists that cannot be read: every script file is asked.
- **C-4.9** A file inside a repository's `.git` folder, and a worktree's `.git` file, are refused: git writes there, an agent never does.
- **C-4.10** For a builder's call (C-5.11), where this hook would ask (an `ask` row not said yes to in the session, a script the lists let run, an addition under a lock), it refuses instead, the refusal naming the row and ending with the builder's sentence. A row already said yes to, or granted for the pass (C-5.12), is silent for the builder as for anyone.

## 5. The asks hook

We want every prompt on record and no kind asked twice in a session, with a short list that no yes ever covers.

- **C-5.1** Every permission prompt writes one line to `me/logs/asks-<machine>.log`: time, verdict, folder, kind, the call cut at 160 characters.
- **C-5.2** The kind of a shell call is the tool, the program and its first sub-command, then the repository the call runs in (`PowerShell git push @ lorisse`, `Bash cargo test @ app`): the nearest folder holding a `.git` or a `status.yaml` above the first absolute path the call names, else above its folder, by its name; a call outside any repository has no `@` part. A yes in one repository never covers the same call in another. A script is named in its kind by its path from that repository's root, never by its file name alone (`PowerShell powershell method/gate/verify.ps1 @ lorisse`), so a yes to one script never covers another of the same name. A script that stands at the repository's root has its file name for its path: the grant takes that kind when the file is there, at the root of the repository the kind names, and refuses a bare name otherwise. A read of the web is named with its host (`WebFetch docs.example.com`): a yes to one site never covers another. The kind of an edit is the tool and the repository, or the tool and the part's row inside it when a row of its table covers the file (the row whose path is the longest prefix of the file's), whatever the stack.
- **C-5.3** After the owner's yes to a kind, the same kind passes for the rest of the session without a prompt, logged `auto`.
- **C-5.4** A download or an install, an interpreter, a force push in any spelling (`--force`, `-f` in a group, `+ref`, a remote branch deleted), a git call given a configuration for one call, a history rewrite, a recursive delete, a data folder, a key file, a program that runs its next words as a command (`cmd /c`, `powershell -Command`, `pwsh -c`, `bash -c`, `sh -c`, `env`, `xargs`, `nohup`): never granted, prompted every time, logged `never`. Each is known however it is written: in quotes, with git's own options before the verb (`git -C . rebase`), with its flags grouped in any order (`rm -fr`), by any name of the interpreter (`python`, `py`, `node`, `pwsh`). The data folders are the ones `env.LORISSE_DATA_FOLDERS` of the repository's lists names (`;` between them, `<LORISSE>` its folder), matched in a call by their path or their folder's name; no folder's name is written in the hook. The value absent, or the lists unreadable: no prompt is granted at all, each logged `never`, one line on the error stream saying why, the call never failed; an empty value names no data folder.
- **C-5.5** A grant dies with the session; nothing is remembered across sessions or machines.
- **C-5.6** The hook speaks only when a prompt is about to happen; it never allows what a rule list denies.
- **C-5.7** The kinds a pass announced can be granted up front: `grant.ps1 -Kinds <kinds> [-Session <id>]` writes the session's markers as a yes would, the session from `-Session`, else the session id Claude Code sets in its shells; without one it grants nothing and says so. A never-kind, a data folder's among them, is refused, one line each, never written; the data folders' value absent, nothing is granted; so are a fetch of the network, and an edit kind of a row whose `edits` is `locked` or of a repository whose table is not found. An edit kind of a row `ask` is granted as C-5.12 says. A call let through on such a grant is logged `auto`, its kind followed by `granted`. The grant itself always prompts, whatever the shell, the path it is called by or the order of its options: the shell hook asks for it itself (C-6.16), the lists' ask rules only a second guard.
- **C-5.8** The markers of a yes and of a grant live in one folder of the user's local application data that neither the shell nor an edit can write (C-4.6, C-6.12): no agent forges a yes.
- **C-5.9** A script called from a pass's worktree (`<repository>/.claude/worktrees/<name>/…`) passes without a prompt when the lists let the same script of the repository run and the worktree's copy is the same file, byte for byte; it is logged `auto`, its kind followed by `worktree`. A copy that differs, or a script the lists do not name, prompts as before.
- **C-5.10** A read of the web passes without a prompt when its host is one of the documentation hosts the repository's lists name (`env.LORISSE_DOC_HOSTS`, `;` between them), logged `auto`, its kind followed by `docs`. The value absent or empty names no host. Any other read of the web prompts as before, and is still never granted up front (C-5.7).
- **C-5.11** A builder never prompts. A call is a builder's when what Claude Code sends with it names the agent that made it as `builder`, or its permission mode as `dontAsk`. Where a prompt is about to happen for such a call, this hook refuses it with one sentence the builder reads: the call is not part of this pass, it is not to be tried again nor reached another way, and it goes in the report under "left for the agent". The call is logged with the verdict `refused`. A kind granted up front still passes (C-5.7); a never-kind is refused like any other; nothing is kept that a later yes could complete.
- **C-5.12** The up-front grant takes an edit kind of a row whose `edits` is `ask`: the grant's own prompt, which nothing skips (C-6.16), is the owner's yes for that row, and the row is then silent for the session, a builder's edits included. A row `locked` is never granted.

## 6. The shell hook

We want the chain habit stopped at the agent, not at the owner: a chained line is refused with its reason and the agent rewrites it; no prompt is spent. And we want the shell judged by what a call does, since a rule list only sees its first words: git whatever its options, the key files and the layer's own files never reached through the shell, a root never deleted.

- **C-6.1** A shell line holding a second command, or a command run inside it, is refused with the reason "one command per call", naming what was found; the line is read as its own shell reads it, outside quoted text (C-6.6). In both shells that is `;`, `&&`, `||`, a single `&` (the redirects `2>&1`, `>&1`, `&>` are not one), `$( )`, a command in parentheses, a quote left open, a program that runs text as a command (`eval`, `Invoke-Expression`, `Start-Process`, `Invoke-Command`, `Start-Job`, `Invoke-Item`, and their aliases `iex`, `icm`, `saps`, `sajb`, `ii`), found wherever it stands in the line and however its name is written (after the call operator, with a backslash, a backtick or quotes inside the word), and an encoded command (`-EncodedCommand`). In Bash also a backtick, `<( )`, `>( )` and `|&`; there a backslash escapes the next character. In PowerShell also `@( )`, a script block or a hashtable `{ }`, the call operator `&` on a target not written out (a variable, a block), `${ }` naming a path, and a typographic quote (PowerShell reads it as a quote); there the backtick is the escape, and a backslash is a plain character, neither an escape nor a continuation.
- **C-6.2** A pipe into a script block (`ForEach-Object`, `Where-Object`, `%`, `{ }`) or into an interpreter (`sh`, `bash`, `powershell`, `node`, `python`, `perl`, `Invoke-Expression`) is refused.
- **C-6.3** A line that starts a `for`, `foreach`, `while`, `until` or `do` loop is refused.
- **C-6.4** A heredoc (`<<`) is refused.
- **C-6.5** A call of two lines is refused; a continuation or a pipe across lines counts as one. A line ends at a newline, at a carriage return alone, or at the two together, as the shell reads it.
- **C-6.6** Quoted text never counts, as each shell quotes it. In single quotes and a single-quoted here-string (`@'…'@`) everything is text. In double quotes and a double-quoted here-string (`@"…"@`) `;`, `&&`, `&` and `|` are text, but `$( )` is refused, and in Bash a backtick too: the shell runs them there. A commit message holding `;` or `&&`, a here-string of several lines, a pattern with `|`, a URL or a folder with `&` in quotes all pass.
- **C-6.7** One command passes whatever else it holds: a plain pipe into a filter, find's `\;`, `2>&1`, `> $null`, `&>/dev/null`, a variable (`$x`, `${x}`, `$env:PATH`), the call operator on a program written out, a word such as `for` among the arguments.
- **C-6.8** A call of another tool is silent; input that is not JSON, empty input, a shell call with no command, or any failure of the hook refuses the call with one line on the error stream, a refusal no rule list can override. The lists and the plugin wire the hooks alike: the same timeouts, and a block when a hook that runs before a call fails. The hooks read their input as the UTF-8 bytes Claude Code sends, and their cases send it the same way, through the hook's real entry, a typographic quote and an accented letter among them.
- **C-6.9** git is let through, wherever `-C` and its options sit, for the reads, `add`, `commit`, `fetch`, `pull --ff-only`, `merge`, `worktree`, `branch` (no forced delete), `switch` and the checkout of a branch, and for a plain push of a repository the lists name as the agent's own (a remote by its name, no force, from that repository's own folder, not a worktree of it); a git call piped into anything but a read-only filter is not. The let-through holds only for a line that is that one git call, each of its options one the hook knows whole (C-6.15): the git decision reads the whole line again itself.
- **C-6.10** Every other git call prompts: any other push, a force in any spelling, an explicit address, `clone`, `config`, a configuration given for one call, `rebase`, `reset`, `clean`, `filter-*`, a forced branch delete, `remote add` or `set-url`, the checkout of a file.
- **C-6.11** A call whose text names a key or token file (`anthropic_key`, `mail_token`, `config/token`, a path ending in `_token`, a `.pem`, `~/.ssh`, an `id_rsa`) is refused, whatever the command and whatever its quoting; so is a wildcard that can reach one (`*_key`, `mail_tok*`, `id_*`), and a read of a whole folder that holds one.
- **C-6.12** A redirect into a file is refused (a stream to `$null`, `/dev/null` or another stream passes); a writing command naming a path under a row of the table whose `edits` is `ask` or `locked`, under `~/.claude`, in the folder of the grant markers, inside a `.git` folder, a key file, a script the lists let run without asking (C-4.8), or a path in an unusual form (an 8.3 short name, a stream suffix, a device or network path) is refused; the paths are compared after full resolution, relative ones from the call's folder, a wildcard by the places it can reach. A writing command whose target cannot be read from the line (a variable the hook does not resolve; it resolves `~`, `$HOME`, `$PWD` and `$env:USERPROFILE`) is refused. A link or a junction made toward a protected path (`New-Item` with a target, `mklink`, `ln -s`) is refused as a write there is. For a copy (`Copy-Item`, `cp`, `copy`, `xcopy`, `robocopy`) the path judged is where it writes, its last path or its destination: a protected file it only reads passes. Those files change through Edit and Write, where the edit hook asks.
- **C-6.13** A recursive delete of a root (a drive, the home folder, the users' folder, the folder holding the repositories, Windows) is refused, whatever the order or the spelling of its flags, however the command's name is written (a backslash or quotes inside it, an alias: `rm`, `del`, `erase`, `ri`, `rd`, `rmdir`), and when the root reaches it through the pipe.
- **C-6.14** A clone in any folder, no line edited: the three hooks and `grant.ps1` name no folder of a machine. Each finds its repository from its own folder (above `claude-code/hooks`, the plugin's, any junction on the way followed, holding `method/` and `me/`; else the folder `LORISSE_REPO` names), with the one helper the skills use (`repo_root.ps1`, the same file); the install writes that folder in the lists it registers the hooks with, and the lint checks what is written (`claude-code/lists/CONTRACT.md` C-4.12). The agent's own repositories are `env.LORISSE_PUSH_REPOS` of that repository's lists, `<LORISSE>` in it read as its folder, compared through junctions. No repository found, or no helper beside the hook: the shell hook refuses every shell call (exit 2), the asks hook lets nothing through, `grant.ps1` grants nothing.
- **C-6.15** git accepts any start of an option's name that is not ambiguous (`--forc`, `--mirr`, `--del`, `--har`, `--amen`). The hook lets a git call through only when each of its options is on the hook's own list for that sub-command, written whole; any other option, known to git or not, shortened or not, prompts. The list holds no option that forces, deletes on the remote, rewrites history or sets a configuration.
- **C-6.16** A call that runs `grant.ps1` is asked by the shell hook itself, every time, whatever the lists allow: by any path, in either shell, with its options in any order.
- **C-6.17** The hooks can be asked by hand what they would answer, with nothing run. One script of this folder, named in the README, shows a prompt; a line typed there is taken as a shell call of the shell chosen, or, after the word `edit`, as a file to change; it is handed to the real hooks through their real entry, and the answer is one line: `let through`, `asks` or `refused`, with the hook's reason and, for a prompt, the kind it would be logged under. The line typed is never run and no file is touched. It judges against a small made-up repository it makes under `target/`, with a locked row, an ask row, an open row, a data folder and a script the lists let run, so its answers are the same any day; an empty line ends it.
- **C-6.18** A reading program that writes when it is given an option or a second file is judged as a write when it carries it, whatever the lists allow for its reading form: `sort` with `-o` or `--output`, `uniq` with a second file. Toward a protected path it is refused as any shell write is; elsewhere it is asked.
- **C-6.19** For a builder's call (C-5.11), where this hook would ask (git that prompts, the grant, a write it asks for), it refuses instead, its reason ending with the builder's sentence. What it lets through and what it refuses to anyone are unchanged.

## 7. Behaviour

| Situation | Reaction |
|---|---|
| hook input empty or not JSON | the shell hook and the edit hook refuse with one line; the asks hook logs nothing and the prompt happens |
| a hook fails or times out before a call | the call is blocked (the hooks are wired to block on their own failure, in the lists and in the plugin) |
| the repository has no `status.yaml` | the edit hook is silent |
| the lists name no repository as the agent's own | every push prompts |
| the lists hold no `LORISSE_DATA_FOLDERS` | the asks hook grants nothing, every prompt logged `never`, one line on the error stream; `grant.ps1` grants nothing, exit 1 |
| the hooks' repository not found (a plugin taken from a cache with no `me/`, `LORISSE_REPO` unset) | every shell call refused with one line, exit 2; no prompt let through by the asks hook; no grant written |
| the repository reached through a junction | the junction followed: the same repository, the same push let through |
| `me/logs/` missing in the agent's repository | the asks hook creates it |
| the marker folders missing | created on the first grant, a yes's or `grant.ps1`'s |
| `grant.ps1` given an edit kind of a repository not on disk yet (a worktree not made) | that kind refused; grant it once the worktree exists |
| a shell call outside any repository | its kind has no `@` part; a yes to it covers only calls outside a repository |
| `grant.ps1` finds no session id | nothing granted, one line, exit 1 |
| `grant.ps1` given a never-kind | that kind refused with one line, the others granted, exit 1 |
| the one-command hook refuses | the agent reads the reason and calls again, one command each; the owner sees nothing |
| a builder's call that would prompt | refused with the builder's sentence, logged `refused`; the owner sees nothing, the agent reads it in the report and in the log |
| a call whose text holds square brackets | judged as any other call: its words are text, never a pattern that can fail |

## 8. Wanted, not promised yet

- the one-command hook on each of the owner's machines, by a user-level install on each (`claude-code/install/sync-claude.ps1`)
- the asks hook's kind for the Agent tool naming the subagent's purpose
- a junction or a link whose target is a protected folder, written through: the paths are resolved as text, not through the file system's links

## 9. Non-goals

A hook never loosens a deny, never downloads, never writes outside its log and its markers, never runs after the call.
