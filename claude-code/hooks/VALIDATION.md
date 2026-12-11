# claude-code/hooks — validation

> written by Lorisse 2026-10-24 · reviewed by the owner: not yet

This part is validated two ways:

- **By the gate**: the cases of `claude-code/hooks/test_hooks.ps1`, which hand each call to the hooks as Claude Code does. Promise by promise, it is in the table at the end.
- **By hand**: the steps below, typed at the prompt of `claude-code/hooks/ask_hooks.ps1`. The real hooks answer each line; nothing typed there is ever run, and no file changes. It judges against a small sample it makes, the same at each start: the repository `garden` with a locked row `done`, an ask row `review` and an open row `draft`; a second repository, `orchard`; a data folder, `diary`.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in about a quarter of an hour.
2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/hooks/ask_hooks.ps1`.
   - See: a few lines saying what it is, then the prompt `hooks> `. Every step below is typed there; `?` lists what can be typed, and Enter on an empty line ends the tool.

## The shell: one command, and git by what it does

- [ ] **H-1** A line holding two commands is refused; git passes or asks by what it does.
  It proves C-6.1, C-6.9, C-6.10 and C-6.15: the chain habit is stopped at the agent, and git is judged whatever its options.
  1. Type `git status`.
     - See: `let through`, a read or a local change.
  2. Type `git status; git push`.
     - See: `refused`, one command per call: the line holds a `;` chain.
  3. Type `git push origin main`.
     - See: `let through`: `garden` is the sample's own repository.
  4. Type `git push --force origin main`.
     - See: `asks`, a force push, logged as "PowerShell git push @ garden", never remembered: asked every time.
  5. Type `git push --forc origin main`.
     - See: `asks`, an option not on the hook's list for push, written whole.
  6. Type `cd ../orchard`, then `git push origin main`.
     - See: `asks`, a push of `orchard`, not a repository the lists name as the agent's own; a yes is remembered for the rest of the session.
  7. Type `cd ../garden`.
     - See: the tool says the calls run from `garden` again.

## What the shell never reaches

- [ ] **H-2** A key file, a root, a script the lists let run and the grant are out of the shell's reach.
  It proves C-6.11, C-6.12, C-6.13 and C-6.16: the layer's own files and the keys change or are read by no shell line.
  1. Type `Get-Content config/anthropic_key`.
     - See: `refused`, this call names a key or token file.
  2. Type `Copy-Item tools/tidy.ps1 elsewhere.ps1`.
     - See: `let through`: the shell hook is silent, the copy only reads the listed script.
  3. Type `Copy-Item elsewhere.ps1 tools/tidy.ps1`.
     - See: `refused`, the copy would write a script the lists let run without asking.
  4. Type `Remove-Item -Recurse -Force C:\`.
     - See: `refused`, a recursive delete of a root.
  5. Type `bash`, then `rm -rf ~`.
     - See: the tool says Bash is on; then `refused`: the home folder holds key files, the first reason the hook meets.
  6. Type `powershell`, then `powershell -NoProfile -ExecutionPolicy Bypass -File grant.ps1 -Kinds "PowerShell git status @ garden"`.
     - See: the tool says PowerShell is on; then `asks`: every run of the grant is your yes, never remembered.

## The table is the law on edits

- [ ] **H-3** A locked row refuses, an ask row asks once, an open row is silent.
  It proves C-4.1, C-4.2, C-4.3, C-4.7, C-4.8 and C-4.9: your table decides every file change, with one prompt a row a session.
  1. Type `edit done/README.md`.
     - See: `refused`, locked by `status.yaml`, row `done`; only you unlock it.
  2. Type `log`, then `wish`.
     - See: two answers that start with `asks`, the first for a new row at the end of the run log, the second for a new wish: under a lock these two additions get a prompt, every other edit a refusal.
  3. Type `tick`.
     - See: `refused`: under a lock only a new row at the end of the run log passes there.
  4. Type `edit review/notes.md`.
     - See: `asks`, the row `review` says ask, logged as "Edit garden/review".
  5. Type `yes`, then `edit review/notes.md` again.
     - See: your yes remembered for the session; then `let through`.
  6. Type `edit draft/notes.md`.
     - See: `let through`.
  7. Type `edit .git/config`.
     - See: `refused`, inside a `.git` folder: git writes there, an agent never does.
  8. Type `edit tools/tidy.ps1`.
     - See: `asks`, a script the lists let run without asking.

## What a yes covers

- [ ] **H-4** Some calls ask every time, whatever was said before.
  It proves C-5.2, C-5.4, C-7.1 and C-7.2: a yes covers one kind, and no yes ever covers a program that runs its next words, nor a data folder, read by the shell or by a reading tool.
  1. Type `powershell -Command "git status"`.
     - See: `asks`, logged as "PowerShell powershell -Command @ garden", never remembered.
  2. Type `yes`, then the same line again.
     - See: the tool says the asks hook keeps no yes for it; then it asks again.
  3. Type `Get-Content ../diary/notes.md`.
     - See: `asks`, never remembered: `diary` is the data folder, and the shell hook asks for it itself.
  4. Type `read ../diary/notes.md`.
     - See: `asks`, logged as "Read diary", never remembered.
  5. Type `read draft/notes.md`.
     - See: `let through`: a read anywhere else is silent.
  6. Press Enter on an empty line.
     - See: the tool ends.

## In a real session

- [ ] **H-5** A prompt of a real session is on record, and a yes holds for the rest of that session.
  It proves C-5.1, C-5.3 and C-5.5. It is the one step that needs a session of Claude Code, in this repository.
  1. Ask the agent to run `git config user.name`.
     - See: a permission prompt. Answer yes.
  2. Ask it to run the same command again.
     - See: no prompt.
  3. Open the newest file of `local/logs` whose name starts with `asks-`, at its end.
     - See: three lines of the kind "git config @ method" (the folder's name of your clone): one marked `ask`, one marked `yes`, then one marked `auto`.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow what you type; these tables follow the contract.

The cases of `test_hooks.ps1` ask the hook for its decision on a call, in a made-up folder with its own table and its own lists, or send the call as Claude Code does and read the answer; four kinds: **refused**, a call the hook must stop; **asks**, a call that must prompt; **let through**, a call it lets run or leaves to the lists; **input**, what it does with what Claude Code sends. Their names stay in the script.

| What is checked | Cases | Clauses |
|---|---|---|
| a second command or a command inside the line refused, as each shell reads it: a chain, a single `&`, `$( )`, a backtick, a block, a program running text wherever a command starts and however its name is written, a line ended by a carriage return | 79 | C-6.1 to C-6.5 |
| a command inside double quotes refused, where the shell still runs it | 5 | C-6.6 |
| one command let through, whatever it holds | 28 | C-6.6, C-6.7 |
| git let through, wherever `-C` sits | 14 | C-6.9 |
| git's let-through only for the one git call: the git decision asked alone | 4 | C-6.9 |
| git that prompts: other pushes, a force in four spellings, an address, clone, config, `-c`, rebase, reset, clean | 22 | C-6.10 |
| a key file named, in pieces, by a wildcard that can reach one, or a folder holding one read: refused | 29 | C-6.11 |
| git's options: a shortened or unknown one asks, the whole ones on the hook's list let through | 25 | C-6.15 |
| a shell write into the layer's own files, `~/.claude`, the markers, an odd path, a script the lists let run, a `.git` folder; a redirect; a target behind a variable, a link toward a protected path; a copy judged where it writes | 71 | C-6.12 |
| a recursive delete of a root refused, by any name of the command, through the pipe, inside another shell's command, in each spelling the deny list once held with a glued star | 35 | C-6.13 |
| a call that runs `grant.ps1` asked by the shell hook, by any path, in either shell; a call that only names it let through | 21 | C-6.16 |
| the shell hook's input: refused when it cannot judge; the plugin wired as the lists | 8 | C-6.8 |
| the hooks' real entry: the call sent as UTF-8 bytes to the hook run as a process, a typographic quote and an accented letter among them | 12 | C-6.8 |
| a word no path can be (a pattern holding a pipe sign, a quote, an angle bracket, a wildcard or a control character) where a path is looked for: judged, never a failure, in both shells and through the real entry; beside a locked row's file, the write still refused | 93 | C-6.8, C-6.12 |
| square brackets in a call (a commit message, a quoted prompt, a read, a write, `git -C`), well formed or left open beside a wildcard: text, never a pattern that fails, in both shells, through the real entry and in the asks hook; a bracket class still reaching a key or an ask row refused | 30 | C-6.8, C-6.11, C-6.12 |
| a reading program that writes with an option or a second file: refused toward a protected path, asked elsewhere, its reading forms left | 74 | C-6.18 |
| the edit hook: the rows, the resolved path, its input; this repository's own table, Claude Code's entry page asked and the token counter's page silent | 14 | C-4.1 to C-4.6 |
| every table above a file read, the strictest wins: a table planted deeper never loosens a row, the shell alike | 10 | C-4.4 |
| a script the lists let run asked before an edit, once a session, refused under a lock; lists that cannot be read | 12 | C-4.8 |
| a `.git` folder and a worktree's `.git` file refused to an edit | 5 | C-4.9 |
| the edit hook under a lock: a run-log row or a wish asks, any other change refused, the same edits on an open part let through | 34 | C-4.7 |
| the asks hook's kind (a script by its path, a web read by its host) and its never list however written, the data folders read from the lists (by path, by name, another folder not one, the value absent) | 49 | C-5.2, C-5.4 |
| a script at the repository's root granted by its file name when it stands there, a worktree's root too, the asks hook's kind matching the grant; a bare name refused otherwise | 7 | C-5.2 |
| the up-front grant: granted, a script's kind in the path form, and its refusals (the never-kinds as kinds, the old form, a data folder, the value absent among them) | 21 | C-5.7 |
| a worktree's copy of a listed script let through on the same bytes; a documentation host let through | 16 | C-5.9, C-5.10 |
| a builder's prompt refused by the asks hook with the sentence, logged `refused`, nothing pending; a kind granted up front and a worktree's copy still passing; anyone else prompted as before | 11 | C-5.11 |
| an edit kind of an ask row granted up front, the row then silent for an edit and for a builder's; a locked row refused | 5 | C-5.12 |
| a delete, a move or a rename asked every time, however written, its yes never remembered, none granted up front, a builder's refused; near-misses asked as before | 51 | C-5.13 |
| the owner's own file: his push repositories, data folders and documentation hosts read before the lists', the lists' when it is absent, names none or cannot be read | 15 | C-5.14 |
| the own file's allow rules: a script they run asked before an edit and its shell write refused, every script asked when the file cannot be read | 4 | C-4.8, C-6.12 |
| the own file itself: an edit asked every time, no yes remembered, its prompt never granted, a builder's edit refused; a shell write refused, by its path and by a wildcard, a read of it let through | 7 | C-4.11 |
| the edit hook for a builder: an ask row, a listed script, an addition under a lock refused with the sentence; a row said yes to silent; anyone else asked as before | 13 | C-4.10 |
| the shell hook for a builder: git that prompts, a push of another repository, the grant, `sort -o` refused with the sentence; what is let through or refused to anyone unchanged | 11 | C-6.19 |
| no fixed folder: a copy of the repository in a folder with a space under `target/`, reached directly and through a junction; hooks with no repository above them; the one helper; no skill script running the grant or the install | 14 | C-6.14 |
| one folder of a data folder open: the value read (one folder opens; the data folder itself, a confidential one, one outside, an empty or absent value open nothing); git `add` and `commit` there with a path inside let through, any other git call there, the root, `..`, the name alone asked; the asks hook naming the open folder in its kind, a yes there never covering the rest; the grant refusing such a kind | 37 | C-5.15 |
| a junction hides nothing: a file or a git folder reached through a junction into a data folder asked every time, no yes kept, by the edit hook, the shell hook and the asks hook; through a junction to the open folder judged by the path written; a builder refused wherever a data folder really is | 20 | C-4.12 |
| a data folder read: by Read, Grep and Glob, the folder, under it, a folder holding it, a pattern reaching it, in every spelling of a path, asked, the asks hook naming the tool and the folder, never remembered, never granted; the paths of every day silent and never a failure | 50 | C-7.1 |
| a data folder read by the shell: a path naming it, a folder holding it, a wildcard reaching it, a call run in it, a listing with no path in a folder holding it, in both shells, a git read among them; what the hook refuses or asks already kept, for its own reason; quoted text no path | 46 | C-7.2 |
| an open folder of a data folder read as any other, by the reading tools and the shell; a pattern or a folder above it, a path through it by `..` asked | 14 | C-7.3 |
| a junction into a data folder or to a folder holding it asked, by the reading tools and the shell; to the open folder judged as written | 15 | C-7.4 |
| a builder's read or shell call reaching a data folder refused with the sentence, under the open folder too, as written or through a junction | 15 | C-7.5 |
| the read hook's input: refused when it cannot judge, exit 2; the data folders' value absent, the lists unreadable, no repository: every read asked, one line said; an empty value: silent; the own file's value first; wired before a read, blocking on its failure | 19 | C-7.6 |
| the hooks asked by hand: `ask_hooks.ps1` over its sample, each line handed to the real hooks, one line of answer, nothing run, no file changed, nothing written outside its sample, the same at each start; its prompt with its lines on stdin | 51 | C-6.17 |
| by hand only: the prompt logged as the owner sees it, a yes held for the session and dying with it, a denied call never logged `auto` | — | C-5.1, C-5.3, C-5.5, C-5.6 |

### By clause

| Clause | Automated (count · kind) | By hand |
|---|---|---|
| C-4.1 | 1 case · refused (a locked row) | H-3 |
| C-4.2 | 3 cases · asks (an ask row prompts, then silent after the yes's marker; this repository's own table: Claude Code's entry page under the row `tool`) | H-3 |
| C-4.3 | 3 cases · let through (an open row, a file outside any repository; this repository's own table: the token counter's page, the longest path winning over `tool`) | H-3 |
| C-4.4 | 10 cases · refused and asks (an empty or an open table planted deeper, a deeper table tightening to locked or to ask, the shell hook reading the tables alike) | — |
| C-4.5 | 2 cases · input (not JSON, an unreadable table: refused, exit 2) | — |
| C-4.6 | 5 cases · refused (`..` resolved, capitals, an 8.3 name, a stream suffix, the markers' folder) | — |
| C-4.7 | 34 cases · asks (an addition judged under two locked rows, a run-log row appended, two rows, a Write adding only a row, a wish added, a wrapped wish among the others, a lone "none" replaced, the reason naming the lock); refused (a row in the middle, an older row edited, a step changed with a new row, a box ticked, a row of the wrong cells, a page with no run log, a wish reworded, a wrapped wish lengthened, a clause added elsewhere, the Non-goals' "none" replaced, a wish with a clause changed, a blank line, the README and a source file of the part, a Write changing a line, an old text not there or found twice, a multi-edit, the reason saying what would pass); let through (the same edits on an open part); after a yes (the next addition silent, a tick and the README still refused) | H-3 |
| C-4.8 | 15 cases · asks (asked once, silent after the yes, the Bash rule, the repository's own settings, unreadable lists; a script the owner's own file runs, every script when that file cannot be read); refused (under a lock); let through (no own file: a script no list names) | H-3 |
| C-4.9 | 5 cases · refused (git's configuration file, a git hook, a worktree's `.git` file, capitals and a trailing dot); let through (`.gitignore`) | H-3 |
| C-5.1 | — | H-5 |
| C-5.2 | 15 cases · the kind (a shell call's kind with its repository; a yes in one repository, the same call in another prompted; a script by its path from the root; a yes to one script not covering another of the same name; the same script by a relative path let through on its yes; a script run directly by its path; a web read by its host; a yes to one site let through for that site only); a script at the root by its file name (granted when it stands at the root of the repository named, and at a worktree's root, the worktree's name its repository; the asks hook's kind matching the grant, from either shell; refused: a bare name not at that root, another repository's root script, no repository named) | H-4 |
| C-5.3 | — | H-5 |
| C-5.4 | 41 cases · asks (a force push spelled `+ref` logged `never`, a yes not covering it; a data folder of the lists named by its path, by its name, logged `never`; another folder logged `ask`; the lists without the data folders' value: no grant honoured, one line, the call not failed; logged `never`: `cmd /c` and cmd by its path, `powershell -Command`, `-c` and given words, `pwsh -c` and `pwsh -File`, `bash -c`, `sh -ec`, `env`, `xargs` after a pipe, `nohup`, `py`, python by its path, node in quotes, a force push in quotes, `-f` in quotes, `--forc`, `+ref` in quotes, `-ud`, `git -C . rebase`, a hard reset with git in quotes, a shortened amend, `-c` after `-C`, `rm -fr`, `rm -Rf`, `Remove-Item -Rec`, the grant itself; logged `ask`, not `never`: a script by `-File`, one named after the grants, a plain push, `--follow-tags`, rebase in a commit message, `rm -f`, a script given to bash, cargo test) | H-4 |
| C-5.5 | — | H-5 |
| C-5.6 | — | — |
| C-5.7 | 21 cases · the up-front grant (a granted kind let through, logged `auto … granted`; a never-kind, a data folder of the lists, a fetch, an edit of a locked row, of a repository not found refused; an edit of an open row granted; the data folders' value absent: nothing granted; a script's kind in the path form granted and let through, another script of the same name prompted; the old form by the file name refused, its line saying the new form; refused as kinds: cmd, bash -c, powershell -Command, pwsh, py, env, xargs, nohup, git rebase, the grant itself; a script given to bash granted) | — |
| C-5.8 | the cases of C-4.6 and C-6.12 naming the markers' folder | — |
| C-5.9 | 9 cases · the asks hook (a worktree's copy of a listed script, the same bytes: passes, logged; a copy that differs; a script the lists do not name; the same script outside a worktree) | — |
| C-5.10 | 7 cases · the asks hook (a listed host: passes, logged; another host; the value absent) | — |
| C-5.11 | 11 cases · the asks hook (a builder's call by its agent name: refused, the answer with the sentence, logged `refused`, nothing pending; by its permission mode, by its name in capitals: refused; a never-kind refused, logged with `never`; a granted kind still passes, a worktree's copy of a listed script too; the same call by anyone else prompts as before, a never-kind logged `never`; through the real entry) | — |
| C-5.12 | 5 cases · the up-front grant (an edit kind of an ask row granted, the row then silent for an edit and for a builder's, another session still asked; a locked row refused) | — |
| C-5.13 | 51 cases · the asks hook (logged `ask … once`: each name of a delete, a move and a rename in both shells, in quotes, a backslash or a backtick inside, by a path, by the module's name, after the call operator, at the end of a pipe, git rm, git mv, robocopy moving, the disk skill's remover by `-File` and run directly; after a yes the same delete asks again, no marker, none pending; a listing granted up front passes and the same listing piped into a delete asks; a builder's such call refused); near-misses logged `ask` without `once` (a file named move read, rm as a word, git log of a removed file, robocopy copying, a script named after the prune); the up-front grant refusing, one line each, a delete, a move, a rename, git rm, git mv, git clean, the remover | — |
| C-5.14 | 15 cases · the shell hook, the asks hook and the grant, from a copy under `target/` (no own file: a push the lists do not name asks, a call naming a folder is no data folder's, a host prompts; the own file naming them: its push let through, `<METHOD>` in it the copy, another push still asks, its empty value in place of the lists', a call naming its data folder logged `never` and refused up front, its host passing logged `docs`, another host prompting; naming none of them: the lists' value; a file that cannot be read: as none, three times) | — |
| C-4.11 | 7 cases · the edit guard, the asks hook and the shell hook, from a copy under `target/` (an edit of the own file asked, asked again after a yes, a builder's refused with the sentence, its prompt logged `never`; a shell write of it refused, by its path and by a wildcard; a read of it let through) | — |
| C-4.12 | 20 cases · the edit hook (through a junction to another folder of the data folder: asks, the reason naming the real place, asked again after a yes; through the junction to the open folder and in the open folder by its own path: silent; a builder through either junction, in the open folder, in the data folder by its permission mode: refused with the sentence; a builder elsewhere silent); the shell hook (git through the junction to the open folder let through, through the other asked, a path through it asked; a builder's refused through either, its real place under a data folder, C-7.5); the asks hook (an edit and a read through the other junction: never; an edit through the junction to the open folder named by its path) | — |
| C-5.15 | 37 cases · the value read (one folder opens, labelled; two open, each labelled; empty and absent open nothing); the shell hook (`add` and `commit` with a path inside, from the folder itself: let through; `add` with no path, `commit -a`, `-am`, `commit` with no path, the root named too, a path or a folder leaving by `..`, the name alone, `pull`, the root's `add` by `-C` and from the root, a value naming the data folder itself or `confidential`, `git status` there (a data folder's call, C-7.2): asked; a folder outside an ordinary one; a builder at the root refused); the asks hook (an open folder's commit asked under `@ records/dev/notes`, let through after a yes, the root then `never`; `git status`, `add` with no path, the root named too, `..` there: `never`; a read and an edit there asked under the open folder's name; a builder refused); the grant (a kind naming the open folder by its name or its path, an edit kind: refused) | — |
| C-4.10 | 13 cases · the edit hook (a builder's edit under an ask row, by its agent name and by its permission mode, of a listed script, an addition under a lock: refused, the reason naming the row, the script or the lock, then the sentence; under a locked row refused as anyone's, under an open row silent; under a row said yes to: silent; the same edits by anyone else ask as before) | — |
| C-6.19 | 11 cases · the shell hook through the real entry (a builder's git config by its agent name and by its permission mode, a push of another repository with today's reason then the sentence, the grant, `sort -o` toward a plain file: refused with the sentence; its git status let through, its chain and a write into a locked row refused as anyone's, a call left to the lists silent; anyone else's git config and grant asked as before) | — |
| C-6.1 | 60 cases · refused (`;`, `&&`, the double bar, an assignment before a chain; a single `&` in both shells, `$( )` after git, echo, grep and in PowerShell, a backtick, `<( )`, a subshell, `( )` in PowerShell, `|&`, a quote inside the other in both shells, a backslash in PowerShell neither escape nor continuation, the escapes read per shell, a typographic quote, a quote left open, a call operator on a variable or into a block, a block alone, eval, Invoke-Expression, Start-Process, an encoded command, the walk's four lines; a program running text wherever a command starts and however written: iex joined to the call operator, after it quoted and double-quoted, with a backtick inside, by its module's name, eval with a backslash, in quotes, quotes inside, iex after an assignment spaced and joined, eval after nohup, after env and a setting, after a setting, the aliases icm, saps, sajb, ii); let through (iex as a pattern, Invoke-Expression as a help topic, start as a pattern, eval as a word, eval in a git grep, an assignment of a quoted value) | H-1 |
| C-6.2 | 6 cases · refused (four script blocks, a pipe into a shell, into `iex`) | — |
| C-6.3 | 4 cases · refused (two bash loops, a PowerShell loop, `ForEach-Object` alone) | — |
| C-6.4 | 1 case · refused (a heredoc) | — |
| C-6.5 | 8 cases · refused (a second line; a carriage return alone in both shells, a carriage return and a newline); let through (a continuation ending in a carriage return and a newline in Bash, in a carriage return alone in PowerShell, a here-string of such lines, a trailing carriage return and newline) | — |
| C-6.6 | 18 cases · let through (quoted text: a message, a here-string, a pattern, a pipe; a message in single quotes in both shells, a single-quoted here-string holding `;` `&&` `&` `$( )`, a double-quoted one holding `;` `&&` `&`, a URL and a folder with `&` in both shells, the backtick escapes of a PowerShell string); refused (`$( )` in a double-quoted message in both shells, a backtick in Bash's, `$( )` in a PowerShell string and in a double-quoted here-string) | — |
| C-6.7 | 15 cases · let through (one command with a filter, a find, a continuation, a stream redirect in both shells, `&>/dev/null`, variables in both shells, escaped signs, the call operator on a path written out …); never refused, Bash's `$HOME` asked for C-7.2 only (the home folder holds the made-up data folder) | — |
| C-6.8 | 140 cases · square brackets as text (a commit message and a quoted prompt holding a word in brackets, one left open beside a wildcard, a read, a write and `git -C` with a bracket class or one left open, in both shells; seven through the real entry; the asks hook logging such a call); input (a chain, a single `&` and a git read answered in JSON; another tool silent; not JSON, empty, no command refused, exit 2; the plugin's hooks wired as the lists', timeouts and a block on failure; through the real entry, UTF-8 bytes to the hook run as a process with no console: a typographic quote and a typographic apostrophe refused in PowerShell, a typographic quote let through in Bash, an accented letter in a commit message let through, in a path of an ask row refused, elsewhere let through, a carriage return alone refused, iex after the call operator refused, the copy of today let through and swapped refused, the grant asked; the asks hook logging an accented letter whole); a word no path can be (two grep patterns holding a pipe sign, parentheses, braces and a bracket class, let through in Bash and in Select-String, through the real entry too; each of the angle brackets, the quote, the pipe sign, the two wildcards and a control character in a read's path, a `-Path` value, a write's path, a copy's destination, a recursive delete's path, `git -C`, a checkout's name, and in Bash a read, cp's target, `rm -rf` and a sed file: a decision, never an error; six of them through the real entry; such a pattern beside a locked row's file: the write still refused, by sed and by Copy-Item, through the real entry too); a path that cannot be reached (the path test throwing an IOException: no such path, the call judged; throwing another failure: not swallowed, the call not let through) | — |
| C-6.9 | 18 cases · let through (the reads, add, commit, fetch, pull, merge, worktree, branch, switch, checkout, a filter after, a push of its own); the git decision asked alone (an allow for the one git call, a deny for a second command or a `$( )`, an ask when git is not first) | H-1 |
| C-6.15 | 25 cases · asks (the shortened spellings of a force, a mirror, a remote delete, a hard reset and an amend, an unknown option, `-u`, a value given to a flag); let through (twelve whole calls of every day) | H-1 |
| C-6.16 | 21 cases · asks (the grant in the lists' spelling, its options in another order, `-Kinds` first in Bash, by a relative path, by backslashes in Bash, in capitals with `-f`, run directly, by its file name quoted, through `-Command`, through `cmd /c`, through pwsh); let through (the grant read by Get-Content and by cat, a path under the markers' folder read, a page named after the grants read, a commit message holding the word, the grant's diff, added to git, its history, a test named after the grants run, the hooks' cases run) | H-2 |
| C-6.17 | 51 cases · the tool over its sample, one line of answer for each line typed, exit 0 whatever the verdicts: refused (a chain, a key file in both shells, the swapped copy, an edit under the locked row, a tick, an edit inside `.git`, a recursive delete of the home folder); asks (a force push never remembered, another repository's push, a data folder never remembered, the shell hook asking for it itself, a read of the data folder logged as "Read diary", the grant itself, a run-log row, a wish, an edit under the ask row, an edit of the listed script); let through (a plain push of its own repository, a copy only reading the listed script, a read anywhere else, an edit under the open row, a git read piped into a filter); a yes to a shell call and to an edit, the same line then let through; a yes to a read of the data folder keeping nothing; the folder changed, the shell switched, a line that would create a file answered; nothing typed run, no file of the sample changed, nothing written in this repository's log or the user's markers, the markers in the sample's own folder; the sample under the repository's target folder; two starts the same; `-Edit`, `-Line` with `-Shell bash`, a path outside the sample not judged, an edit's and a read's, `?` listing the forms, the read form among them; the prompt with its lines on stdin: the opening lines, one answer a line after `hooks> ` in order, an empty line and the end of input ending it | every step |
| C-7.1 | 50 cases · the read hook through its real entry: asks (Read of a file under the data folder, the folder itself, a folder under it, a folder holding it; by forward slashes, in capitals, by `..`, by the Git Bash form, by a relative path, by an 8.3 short name, a stream of a file, the folder by a stream suffix, a trailing dot, a device path, the drive's administrative share, a network path, square brackets; Grep in it, with no path run in it and in a folder holding it, an absolute glob under it; Glob by a wildcard folder, `**`, a bracket class, a brace group, a pattern leaving its path by `..`, with no path run in it, its path the folder); silent (a read elsewhere, a folder whose name holds the folder's, a sibling, Grep elsewhere with no path and with a relative glob, a Glob pattern that cannot reach it, `**` elsewhere; a file not there, a space, an accent, square brackets, a bracket left open, a drive not there); the asks hook (Read, Grep and Glob logged `never` as `Read records`, `Grep records`, `Glob records`, asked again after a yes; a read elsewhere logged `ask`); the grant refusing each of those kinds | H-4 |
| C-7.2 | 46 cases · the shell hook, in both shells: asks (a read of a file under it, a listing of it, of a folder holding it, a search under it, a wildcard reaching it, a copy from it, a git read by `-C`, a git read run in it, any call run in it, a relative path, a value given to an option, a listing with no path run in a folder holding it, the Git Bash form, inside `cmd /c`; the reason naming the path and the folder; through the real entry in both shells); kept (a chain and a key file refused, git `add` at its root asked for the reason of C-5.15 first); silent (another command with no path in a folder holding it, the folder's name in quoted text, a folder whose name holds its name, a sibling); the asks hook (a listing of a folder holding it, a git read, a wildcard: `never`; a call elsewhere `ask`) | H-4 |
| C-7.3 | 14 cases · the read hook silent under the open folder (Read, Grep by path and run there, Glob); asks above it (a Glob whose fixed part is above it, the folder above it, a path through it by `..`); the shell hook leaving a read there and a call run there to the lists, in both shells, asking for a path leaving it by `..`; the asks hook logging a read there `ask` | — |
| C-7.4 | 15 cases · the read hook (Read through a junction into the data folder, the junction itself, a junction to a folder holding it, Grep and Glob through them: asks, the reason naming the junction; through the junction to the open folder: silent; a file beside: silent); the shell hook in both shells (a read through the junction, a listing through the junction to a folder holding it: asks; through the junction to the open folder: silent); the asks hook naming it `Read records`, `never` | — |
| C-7.5 | 15 cases · a builder, by its agent name and by its permission mode: the read hook refusing with the sentence a Read under the data folder, under the open folder, through the junction to it, a Grep run in it, a Glob reaching it; the shell hook refusing a read under it, under the open folder, git `add` there, a call run there, a read through the junction to it; a builder's read elsewhere and anyone else's under the open folder silent | — |
| C-7.6 | 19 cases · the read hook: refused, exit 2 (not JSON, empty input, a Read with no file, a Glob with no pattern, a Read with no input, no reader of the data folders beside it); silent (another tool; Grep with no path and no folder given, judged); no table and no rule list read; a copy under the made-up folder: the value absent (a read asked, the line said, a builder's refused, a Read with no path still refused), the lists unreadable (asked), the value empty (silent), the own file's empty value first (silent), no repository above it (asked); the lists and the plugin wiring it before Read, Grep and Glob, a timeout of 15, a block on failure | — |
| C-6.18 | 74 cases · refused (eight spellings of `sort -o`, `--output` and `uniq <in> <out>`, in a pipe too, toward a locked row, an ask row, the lists, a listed script; grouped, shortened, past a wrapper, a variable, PowerShell's native sort: 44); asked (each spelling toward a plain file, 14); let through (the reading forms, a pipe ending on sort or uniq, PowerShell's Sort-Object: 16); the real entry and the hooks asked by hand among them | — |
| C-6.10 | 22 cases · asks (another repository's push, four spellings of a force, a remote delete, an address, a missing folder, clone, config, `-c` before and after `-C`, rebase, reset, clean, branch -D, set-url, a file checked out, a pull that merges, filter-branch, a pipe into another program) | H-1 |
| C-6.11 | 31 cases · square brackets (a bracket class reaching a key refused; a bracket left open beside a key's name read as text, no key reached); refused (a key by `cat`, a token by `Get-Content`, quoted, a `_token` path, a `.pem`, `~/.ssh`; a wildcard on a key's name: `*_key`, `mail_tok*`, `id_*`, `*.pem`, `config/tok*`, a `?` inside; a wildcard reaching a key on the disk, a short one, one given to `-Filter`; a key in pieces: quotes, a backtick, a backslash in Bash; a whole folder holding a key copied, archived, searched); let through (a word holding `_tokens`, a wildcard in a folder holding none, the other file of a folder holding one, a listing of that folder, going there, a wildcard of notes, of tests, a search of a folder holding none) | H-2 |
| C-6.12 | 77 cases · the owner's own file (a write of a script its allow rule runs refused); square brackets (a bracket class written under an ask row refused in both shells, a bracket left open beside a wildcard under an ask row refused; the same in a plain folder, in both shells: no failure); refused (a script the lists let run, by its path, by a Bash rule, by a wildcard; a path inside `.git`, direct, relative and by a wildcard; an ask row, the lists, a relative path from the folder, the table, `tee`, a locked row, `~/.claude`, the markers, `..`, capitals, a wildcard, an 8.3 name, a stream suffix, a redirect into the hooks, into any file, `>&` into a file, a path in `${ }`; a target behind a variable in both shells, in double quotes, in the middle of a path, an environment variable not resolved, given to `-Destination:`, to mkdir; a junction toward an ask row, a symbolic link toward a listed script, a hard link toward a locked row, mklink through `cmd /c`, `ln -s` toward the table; a copy onto a listed script (today's, swapped), onto the lists with `-Destination` first, with the source named by `-Path`, by `cp -t`, by `--target-directory=`, by robocopy, by xcopy, a copy with no destination into the call's folder, a move judged by its source); let through (a write elsewhere, a redirect to `$null`; `~`, `$HOME`, `$PWD`, `$env:USERPROFILE` resolved; a variable as the value written, as Set-Content's positional value, a `$` in single quotes, in sed's script, as a copy's source, `-Force:$true`; a junction between two open folders, a file whose value names an ask row; today's copy reading a listed script, a copy reading the lists, cp reading a listed script, robocopy and xcopy out of the lists) | H-2 |
| C-6.13 | 35 cases · refused (`rm -rf /`, `-fr`, `-r -f ~`, `--recursive /c`, `Remove-Item -Force -Recurse C:\`, `-r $HOME`; the spellings of the deny rules that never fired, `rm -rf /*`, `~/*`, `C:*`, `c:*`, `/c/*`, `Remove-Item -Recurse -Force C:\*`; the name with a backslash, in quotes, quotes inside, a backtick inside; the aliases ri, rd, rmdir, del, erase; the module-qualified name, `-Recurse:$true`; a root through the pipe from Get-Item, a string, xargs, the call's folder; inside `cmd /c`, inside `bash -c`); let through (a folder of a repository, by a name with a backslash, by rd, through the pipe; xargs rm without `-r`; a root's file deleted without `-r`) | H-2 |
| C-6.14 | 14 cases · the copy in a folder with a space (its own push let through, `<METHOD>` read as its folder; another repository's push asks; a shell write into its hooks refused; an edit of its lists asks; its asks hook logs in its own `local/logs/`), through a junction (its push let through), no repository above the hooks (the shell hook refuses, exit 2, and lets through once `METHOD_REPO` names one; no helper beside it: exit 2; the asks hook lets nothing through; `grant.ps1` grants nothing), the helper the same file as the skills', no skill script naming the grant or the install | `claude-code/install/VALIDATION.md` H-4 |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
