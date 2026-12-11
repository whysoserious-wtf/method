# A pass: launching a builder, its brief, its report

> written by Lorisse 2026-11-10 · reviewed by the owner: not yet

Read when a pass is to launch, a brief to write, or a builder's report comes back. The method's
rule is `method/README.md`, "A pass"; this page is how the agent applies it.

## The worktree and the branch

A build pass runs in its own git worktree (`isolation:
"worktree"` on the Agent call, or a `git worktree add` the brief names), fast-forwards onto
`main` first, commits on its branch once when the checks of what it touched are green (the gate
asked for the checks of what changed; the attribution trailer), and the branch is `agent/<pass>`
at the end. The branch is the builder's; `main` is mine: I read the report, merge the branch or
send it back, and run the whole gate on `main` before a push, before a release and at the start
of a validation. The owner reviews the README / CONTRACT / VALIDATION that changed. A builder
never pushes.

A worktree always lives inside its repository, under `.claude/worktrees/<pass>`: never a folder
beside the repository, in the folder that holds them all. When a brief names a `git worktree add`,
it names that path. At the merge, the worktree is removed and its branch deleted (`git worktree
remove`, `git branch -d`, never forced): a worktree left behind is a folder nobody owns.

Each worktree builds in its own `target/`. What a project's worktree needs besides (a junction
to drop before the remove, a build folder never shared) is the project's own rule, in its
`AGENTS.md`, not here.

## The brief's shape

One page, `briefs/<part>.md` or a scratch file the launch names: the part and the files it may
touch, what to read first, what to build, the checks, the documents to update, and the report's
order last. Every brief repeats:

- **Forward slashes**: call the gate and every script by its forward-slash absolute path,
  `powershell -NoProfile -ExecutionPolicy Bypass -File C:/software/<repo>/scripts/<name>.ps1`.
  A builder's shell may start in another folder, so a relative path is not found; a backslash
  path prompts (the matcher reads `\` as an escape).
- **One command per shell call**: no `;`, `&&`, `||`, no pipe into a filter or a script block,
  no loop, no heredoc, no `python -c`, no second line; a filter is a second call; the hook
  `claude-code/hooks/one_command.ps1` refuses such a line with its reason: rewrite, never retry.
  A helper script goes under the worktree's `target/`.
- **No variable prefix**: `X=... cmd` and `$env:X=...; cmd` both prompt.
- **The names**: the company the owner works for, its products and his work account never appear in what
  a builder writes; "another user", never "colleague".

## The asks, up front

At the launch, one line per permission prompt the pass may raise, by kind ("I'll ask once for
X, because Y"), so the owner answers before the builder starts, never twice for the same kind
in a session.

Every brief names, in its launch fields, the kinds the pass will raise in the asks hook's shape
(`PowerShell git push @ method`, `Edit app/crates/store`; a script by its path from the
repository's root, `PowerShell powershell method/gate/verify.ps1 @ method`, never its bare file
name, which the grant refuses; in a worktree the repository is the worktree's folder name, and a
part under an `ask` row cannot be granted: its first edit prompts). On the owner's yes at the
launch I run `powershell -NoProfile -ExecutionPolicy Bypass -File <the repository>/claude-code/hooks/grant.ps1 -Kinds "<kind>","<kind>"`
(`<the repository>` the folder the open printed on its line `the repository: ...`, in double quotes
when it holds a space: the call prompts every time, the shell hook asks for it itself) with
them before the builder starts, so the builder prompts for nothing it announced; a never-kind is
refused by the script and stays his decision each time.

A pass raises no prompt while it runs. A builder is launched as the subagent type `builder`
(`.claude/agents/builder.md`): its permission mode refuses what would prompt, and the hooks
refuse it too (`claude-code/hooks/CONTRACT.md` C-5.11), each refusal logged `refused`. A part under an
`ask` row is granted with the pass's other kinds, as `Edit <repository>/<row>` (C-5.12): the
grant's prompt at the launch is the owner's yes. When the report lists a call under "left for
the agent", I run it myself, or ask the owner yes or no, grant it and resume the builder with
SendMessage. A session opened before the subagent type existed does not know it: there the launch
names `general-purpose` and the three rules below still hold alone. Three rules hold it:

- The Agent call never comes before `grant.ps1` has run with the pass's kinds, in the same turn.
- The brief gives the builder a closed list of commands (the build and its tests, the gate's
  script, `git add`, `git commit`, a page named to fetch). Anything else the builder does not
  run: it lists it in its report under "left for the agent".
- The try with the real app (a sample made, a built program copied where a plugin reads it, a
  run of `claude`, a `git config` in a sample) is never in a brief. The agent does it after the
  report.

## The six fields

Every launch says six fields and every report returns them in the same order, the launch as the
estimate, the report as the measure: minutes · tokens · dollars · the asks it may raise · the
checks expected (name and count) · the version. Then the report: the commit hash, the
worktree, what was built in a few lines, what was dropped, any departure from the brief.
