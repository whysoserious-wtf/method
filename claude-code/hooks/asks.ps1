<#
.SYNOPSIS
    Hook on permission prompts: log every ask; after one yes, let the same kind through for the session.

.DESCRIPTION
    PermissionRequest (default): reads the call as JSON on stdin, names its kind (the tool and the
    program or the place: `Bash git push @ <repo>`, `Bash powershell method/gate/verify.ps1 @ <repo>`, the
    repository the call runs in or names; `Edit <repo>` or, under a row of its status.yaml,
    `Edit <repo>/<the part's path>`),
    writes one line to local/logs/asks-<machine>.log in the agent's repo, then: a kind the owner answered
    yes to earlier in this session (a marker under %LOCALAPPDATA%\method-grants\asks\<session>-<kind>,
    a folder the shell hook and the edit guard refuse to write) -> allow, no prompt (logged `auto`;
    `auto` and `<kind> granted` when the marker was written up front by grant.ps1); else nothing,
    so the prompt happens (logged `ask`), and a pending marker holding the call's text. Before that
    prompt, two clauses let a call pass (logged `auto`, the kind followed by the clause's word):
    `worktree` (C-5.9), a script run from <repository>/.claude/worktrees/<name>/ whose same script of the
    repository an allow rule of the lists lets run for that tool (the rule's text read in the prefix
    form, `<METHOD>` expanded, slashes and capitals made one; no ask or deny rule hit), the two files
    the same bytes; `docs` (C-5.10), a WebFetch whose whole host is one of `env.METHOD_DOC_HOSTS`.
    The data folders and the documentation hosts are read from the owner's own file (local/settings.own.json)
    when it names them, else from the lists (C-5.14; data_folders.ps1's Get-OwnEnvValue).
    PostToolUse (-Grant): the call ran; if its text is the pending one, the owner said yes: the grant
    is written for the kind (logged `yes`).
    A script is named in its kind by its path from the repository's root (`PowerShell powershell
    method/gate/verify.ps1 @ method`), a read of the web by its host (`WebFetch docs.example.com`).
    The input is read as the UTF-8 bytes Claude Code sends.
    Never granted, prompted every time (logged `never`): a download or an install, an interpreter,
    a force push in any spelling, a git call given a configuration (-c), a history rewrite, a
    recursive delete, a key file, a program that runs its next words as a command (cmd /c,
    powershell -Command, bash -c, env, xargs, nohup), grant.ps1 itself, the owner's own rules
    (local/settings.own.json, C-4.11: they change what the hooks let through) (the list `$never`, and the
    shell hook's reader Get-NeverReason, one_command.ps1 -Lib beside this hook, which knows each
    however it is written; that reader missing, every prompt is a never), and anything naming a data folder: the
    folders `env.METHOD_DATA_FOLDERS` of the repository's lists names (`;` between them, `<METHOD>`
    the repository's folder), by their name or their path (data_folders.ps1 beside this hook). The
    value absent from the lists, or the lists unreadable: no prompt is ever granted (every one
    logged `never`, the note `no METHOD_DATA_FOLDERS`), and one line on the error stream says so;
    the value empty: no data folder. A path written outside every data folder whose real place, junctions
    followed, is under one is a data folder's too (C-4.12). A read by Read, Grep or Glob reaching a data
    folder (C-7.1, Get-DataReadReach of data_folders.ps1: the folder, under it, a folder holding it, a
    pattern reaching it) is never granted, its kind the tool and the data folder's name (`Read records`);
    so is a shell call naming a data folder by a path or run in one (C-7.2, the shell hook's
    Get-DataShellReach). An open folder of a data folder
    (`env.METHOD_DATA_OPEN`, C-5.15): a call naming the data folder only by its path, or by a file under
    it, is judged as any other, its kind naming it by its path from the folder holding the data folder
    (`PowerShell git commit @ records/dev/notes`, `Edit records/dev/notes`); a git call there only as
    `add` or `commit` carrying a path inside it (Get-DataCall, data_folders.ps1).
    Asked every time, its yes covering that call only (C-5.13, logged `ask` with the kind followed by
    `once`): a call that deletes, moves or renames a file (rm, del, erase, rd, rmdir, ri, Remove-Item, mv,
    move, mi, Move-Item, ren, rename, rni, Rename-Item, unlink, robocopy moving or deleting, git rm, git mv,
    git clean) and a run of the disk skill's prune.ps1, read by the shell hook's Get-OnceReason in any
    segment and however written; no grant marker is honoured for it, no pending marker written, so no yes
    is ever remembered; the reader failing on it counts as such a call.
    A builder never prompts (C-5.11): for a call whose JSON names its agent `builder` or its permission
    mode `dontAsk` (Test-BuilderCall, data_folders.ps1 beside this hook), a kind granted up front (or said
    yes to) and the two clauses above pass as for anyone; anything else, a never-kind included, is refused:
    the answer {"hookSpecificOutput":{"hookEventName":"PermissionRequest","decision":{"behavior":"deny",
    "message":"<the builder's sentence>"}}}, the log's verdict `refused` (a never-kind's kind followed by
    `never`), no pending marker written.

.EXAMPLE
    echo '{"session_id":"s1","cwd":"C:\software\app","tool_name":"Bash","tool_input":{"command":"node x.js"}}' |
        powershell -NoProfile -ExecutionPolicy Bypass -File <the repository>/claude-code/hooks/asks.ps1

    The repository (its local/logs/, its lists) is found from this hook's own folder by repo_root.ps1 beside it
    (Get-HookRepo: above claude-code/hooks, the plugin's, else METHOD_REPO). None found:
    nothing logged and nothing let through, the prompt happens.
#>
param([switch]$Grant)
$ErrorActionPreference = 'Stop'
$repo = $null
try { . (Join-Path $PSScriptRoot 'repo_root.ps1'); $repo = Get-HookRepo $PSScriptRoot } catch { $repo = $null }
if (-not $repo) { exit 0 }
$never = '(cargo (add|install|update)|npm (install|i)\b|npx|curl|wget|rustup|winget|choco|\bpip\b|python|\bnode\b|\bperl\b|Invoke-WebRequest|\biwr\b|Invoke-RestMethod|\birm\b|push.*(--force|\s-[A-Za-z]*f[A-Za-z]*\b|\s\+\S|--mirror|--delete|\s:\S)|(?-i:\bgit\b.*\s-c\s)|reset --hard|git clean|git rebase|filter-(branch|repo)|rm -r|Remove-Item.*-Recurse|Format-Volume|anthropic_key|mail_token|config[\\/]token|\.ssh|\.pem|settings\.own\.json)'
# The data folders, from the lists; $null when the value is absent (the safe side: nothing is granted).
$dataFolders = $null
try { . (Join-Path $PSScriptRoot 'data_folders.ps1'); $dataFolders = Get-DataFolders $repo } catch { $dataFolders = $null }
# The shell hook's reading of a line (its words, its program, the never-kinds), loaded without running it.
$reader = $false
try { . (Join-Path $PSScriptRoot 'one_command.ps1') -Lib; $reader = [bool](Get-Command Get-NeverReason -ErrorAction SilentlyContinue) } catch { $reader = $false }
$ErrorActionPreference = 'Stop'
$grantsRoot = Join-Path $env:LOCALAPPDATA 'method-grants'
# The ellipsis of a shortened line in the log, by its code: the source stays ASCII.
$ellipsis = [string] [char] 0x2026

# The UTF-8 bytes Claude Code sends, never the console's code page (C-6.8).
$stdin = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), (New-Object System.Text.UTF8Encoding($false)))
$raw = $stdin.ReadToEnd()
if (-not $raw) { exit 0 }
try { $call = $raw | ConvertFrom-Json } catch { exit 0 }
$tool = [string]$call.tool_name
if (-not $tool) { exit 0 }
$session = if ($call.session_id) { [string]$call.session_id } else { 'nosession' }
$in = $call.tool_input

# The call as one line of text: the command, the file, or the input as JSON.
$text = ''
if ($in -and $in.command) { $text = [string]$in.command }
elseif ($in -and $in.file_path) { $text = [string]$in.file_path }
elseif ($in) { $text = $in | ConvertTo-Json -Compress -Depth 6 }
$text = ($text -replace '\s+', ' ').Trim()

function Kind([string]$tool, $in, [string]$cwd) {
    if ($tool -match '^(Bash|PowerShell)$') {
        $top = Get-ShellRepo ([string]$in.command) $cwd
        $base = Get-ShellKind $tool $in $cwd $top
        if ($top) { return ("{0} @ {1}" -f $base, (Split-Path -Leaf $top)) }
        return $base
    }
    if ($tool -match '^(Edit|Write|MultiEdit|NotebookEdit|Read)$') {
        $p = ''
        if ($in.file_path) { $p = [string]$in.file_path } elseif ($in.notebook_path) { $p = [string]$in.notebook_path }
        return ("{0} {1}" -f $tool, (Get-EditPlace $p))
    }
    # A read of the web, by its host: a yes to one site never covers another (C-5.2).
    if ($tool -eq 'WebFetch') {
        $h = ''
        try { $h = ([uri][string]$in.url).Host.ToLowerInvariant() } catch { $h = '' }
        if ($h) { return "WebFetch $h" }
        return 'WebFetch'
    }
    return $tool
}

# The repository a shell call runs in, as the edit guard finds an edit's: the first absolute path
# the call names, else its cwd; then the nearest folder above holding a .git or a status.yaml;
# its full path (the kind writes its name). Outside any repository: nothing.
function Get-ShellRepo([string]$cmd, [string]$cwd) {
    $start = ''
    foreach ($t in @($cmd.Trim() -split '\s+')) {
        $t = $t.Trim('"', "'")
        if ($t -match '^/([A-Za-z])/(.*)$') { $t = $Matches[1] + ':/' + $Matches[2] }
        # A word no path can be (a pattern holding `|` or `"`) is not a path (C-6.8).
        if ($t.IndexOfAny([System.IO.Path]::GetInvalidPathChars()) -ge 0) { continue }
        if ($t -match '^[A-Za-z]:[\\/]') { $start = $t; break }
    }
    if (-not $start) { $start = $cwd }
    if (-not $start) { return '' }
    $dir = $start.Replace('/', '\')
    try { $dir = [System.IO.Path]::GetFullPath($dir) } catch { return '' }
    while ($dir) {
        if ((Test-Path -LiteralPath (Join-Path $dir 'status.yaml')) -or (Test-Path -LiteralPath (Join-Path $dir '.git'))) { return $dir.TrimEnd('\') }
        $parent = Split-Path -Parent $dir
        if (-not $parent -or $parent -eq $dir) { break }
        $dir = $parent
    }
    return ''
}

# A script by its path from the repository's root, forward slashes (C-5.2); outside it, its full path.
$ScriptLeaf = '(?i)\.(ps1|psm1|sh|bash|bat|cmd|py|js|mjs|cjs|rb|pl)$'
function Get-ScriptPlace([string]$word, [string]$cwd, [string]$top) {
    $full = Resolve-Full $word (Get-Base $cwd)
    if (-not $full) { return $word.Replace('\', '/') }
    if ($top -and (Test-Under $full $top)) { return $full.Substring($top.Length).TrimStart('\').Replace('\', '/') }
    return $full.Replace('\', '/')
}
# The kind of a shell call without its repository: the tool, the program, its first sub-command, the
# words read as the shell hook reads them (quotes off, the call operator skipped); a script by its path.
function Get-ShellKind([string]$tool, $in, [string]$cwd, [string]$top) {
    $cmd = ([string]$in.command).Trim()
    if (-not $reader) { return ("{0} {1}" -f $tool, (($cmd -split '\s+')[0])).Trim() }
    $seg = @(Split-Pipeline $cmd $tool)[0]
    $a = @($seg.args)
    if (-not $a.Count) { return $tool }
    $h = Get-HeadIndex $a
    $word = [string]$a[$h]
    $prog = Get-Program $a $tool
    $rest = @(Get-Rest $a)
    # A script run as the command itself.
    if ($word -match $ScriptLeaf) { return ("{0} {1}" -f $tool, (Get-ScriptPlace $word $cwd $top)) }
    $sub = ''
    if ($prog -in @('git', 'cargo', 'npm', 'gh', 'rustup', 'winget', 'choco', 'pip')) {
        $i = 0
        if ($prog -eq 'git') {
            # The verb wherever -C, -c and the options sit.
            while ($i -lt $rest.Count -and ([string]$rest[$i]).StartsWith('-')) {
                if ($rest[$i] -ceq '-C' -or $rest[$i] -ceq '-c') { $i += 2 } else { $i++ }
            }
        }
        if ($prog -eq 'npm' -and $rest.Count -gt 1 -and $rest[0] -eq '--prefix') { $i = 2 }
        if ($rest.Count -gt $i) { $sub = [string]$rest[$i] }
    }
    elseif ($prog -in @('powershell', 'pwsh')) {
        $run = Get-PowerShellRun $rest
        if ($run.kind -eq 'file' -and $run.script) { $sub = Get-ScriptPlace $run.script $cwd $top }
        elseif ($run.kind -eq 'command') { $sub = '-Command' }
    }
    elseif ($prog -in @('bash', 'sh', 'zsh', 'dash', 'ksh')) {
        if (Get-InnerCommand $seg) { $sub = '-c' }
        else {
            $s = @($rest | Where-Object { -not ([string]$_).StartsWith('-') } | Select-Object -First 1)
            if ($s.Count -and [string]$s[0] -match $ScriptLeaf) { $sub = Get-ScriptPlace ([string]$s[0]) $cwd $top }
        }
    }
    elseif ($prog -eq 'cmd') {
        $c = @($rest | Where-Object { [string]$_ -match '(?i)^/[ck]$' } | Select-Object -First 1)
        if ($c.Count) { $sub = ([string]$c[0]).ToLowerInvariant() }
    }
    return ("{0} {1} {2}" -f $tool, $prog, $sub).Trim()
}

# Where an edit lands: the repository (the nearest folder above the file holding a status.yaml or a
# .git), then the row of its table whose path is the longest prefix of the file's, whatever the
# stack, so a yes on one part never covers another; outside any repository, the path's first two parts.
function Get-EditPlace([string]$p) {
    $full = $p.Replace('/', '\')
    # A file no path can be: named as given, never an error (C-6.8).
    if ($full.IndexOfAny([System.IO.Path]::GetInvalidPathChars()) -ge 0) { return $p }
    try { $full = [System.IO.Path]::GetFullPath($full) } catch { }
    $dir = Split-Path -Parent $full
    $top = $null
    while ($dir) {
        if ((Test-Path -LiteralPath (Join-Path $dir 'status.yaml')) -or (Test-Path -LiteralPath (Join-Path $dir '.git'))) { $top = $dir; break }
        $parent = Split-Path -Parent $dir
        if (-not $parent -or $parent -eq $dir) { break }
        $dir = $parent
    }
    if (-not $top) {
        $parts = @($p.Replace('\', '/') -split '/' | Where-Object { $_ })
        return (($parts[0..([Math]::Min(2, $parts.Count) - 1)]) -join '/')
    }
    $repo = Split-Path -Leaf $top
    $rel = $full.Substring($top.Length).TrimStart('\').Replace('\', '/')
    $best = ''
    $table = Join-Path $top 'status.yaml'
    if (Test-Path -LiteralPath $table) {
        foreach ($line in Get-Content -LiteralPath $table -Encoding UTF8) {
            if ($line -notmatch '^\s*[A-Za-z0-9_.-]+:\s*\{(.*)\}\s*$') { continue }
            if ($Matches[1] -notmatch 'path:\s*([^,}\s]+)') { continue }
            $path = $Matches[1].Trim('"', "'").Replace('\', '/').TrimEnd('/')
            if (-not $path -or $path -eq '-') { continue }
            $hit = $rel.Equals($path, [System.StringComparison]::OrdinalIgnoreCase) -or
                $rel.StartsWith($path + '/', [System.StringComparison]::OrdinalIgnoreCase)
            if ($hit -and $path.Length -gt $best.Length) { $best = $path }
        }
    }
    if ($best) { return "$repo/$best" }
    return $repo
}

# -- C-5.9: a script called from a pass's worktree ---------------------------------------------
# The script a shell call runs, as written (quotes off): the command itself, `powershell -File <script>`,
# or `bash <script>`; nothing else.
function Get-ShellScriptWord([string]$tool, [string]$cmd) {
    $segs = @(Split-Pipeline $cmd $tool)
    if ($segs.Count -ne 1) { return '' }
    $a = @($segs[0].args)
    if (-not $a.Count) { return '' }
    $word = [string]$a[(Get-HeadIndex $a)]
    if ($word -match $ScriptLeaf) { return $word }
    $prog = Get-Program $a $tool
    $rest = @(Get-Rest $a)
    if ($prog -in @('powershell', 'pwsh')) {
        $run = Get-PowerShellRun $rest
        if ($run.kind -eq 'file' -and $run.script -match $ScriptLeaf) { return [string]$run.script }
        return ''
    }
    if ($prog -in @('bash', 'sh')) {
        if (Get-InnerCommand $segs[0]) { return '' }
        $s = @($rest | Where-Object { -not ([string]$_).StartsWith('-') } | Select-Object -First 1)
        if ($s.Count -and [string]$s[0] -match $ScriptLeaf) { return [string]$s[0] }
    }
    return ''
}
# A rule's text compared as Claude Code's prefix form reads it, slashes made one, capitals ignored.
function ConvertTo-RuleText([string]$s) { return (($s -replace '\s+', ' ').Trim().Replace('\', '/')) }
function Test-RuleHit([string]$rule, [string]$tool, [string]$line, [string]$repoFwd, [string]$skillsFwd) {
    if ($rule -notmatch '^(Bash|PowerShell)\((.*)\)$') { return $false }
    if ($Matches[1] -ne $tool) { return $false }
    $body = $Matches[2].Replace('<METHOD>', $repoFwd).Replace('<USER_SKILLS>', $skillsFwd)
    $cmp = [StringComparison]::OrdinalIgnoreCase
    if ($body.EndsWith(' *')) {
        $prefix = ConvertTo-RuleText $body.Substring(0, $body.Length - 2)
        # A star anywhere else is a dead rule: it lets nothing run.
        if (-not $prefix -or $prefix.IndexOf('*') -ge 0) { return $false }
        return ($line.Equals($prefix, $cmp) -or $line.StartsWith($prefix + ' ', $cmp))
    }
    $exact = ConvertTo-RuleText $body
    if ($exact.IndexOf('*') -ge 0) { return $false }
    return $line.Equals($exact, $cmp)
}
# True when the call runs a copy, inside <repository>/.claude/worktrees/<name>/, of a script of the
# repository that an allow rule of the lists lets run for this tool, no ask or deny rule naming it, and the
# two files hold the same bytes. The lists read: the user-level ones (claude-code/lists/settings.user.json of this
# hook's repository) and the repository's own .claude/settings.json and settings.local.json; one missing
# (the user-level) or not JSON: false.
function Test-WorktreeCopy([string]$tool, [string]$cmd, [string]$cwd) {
    $word = Get-ShellScriptWord $tool $cmd
    if (-not $word -or (Test-OddPath $word)) { return $false }
    $full = Resolve-Full $word (Get-Base $cwd)
    if (-not $full) { return $false }
    if ($full -notmatch '(?i)^(?<repo>[A-Za-z]:\\.+?)\\\.claude\\worktrees\\(?<name>[^\\]+)\\(?<rest>.+)$') { return $false }
    $top = $Matches['repo']
    $mine = Join-Path $top $Matches['rest']
    if (-not ((Test-Path -LiteralPath (Join-Path $top '.git')) -or (Test-Path -LiteralPath (Join-Path $top 'status.yaml')))) { return $false }
    if (-not (Test-Path -LiteralPath $full -PathType Leaf) -or -not (Test-Path -LiteralPath $mine -PathType Leaf)) { return $false }
    # The repository's own call: the worktree part cut from the script's word, as the call writes it.
    $repoWord = [regex]::new('(?i)[\\/]\.claude[\\/]worktrees[\\/][^\\/]+(?=[\\/])').Replace($word, '', 1)
    if ($repoWord -eq $word) { return $false }
    $at = $text.IndexOf($word, [StringComparison]::OrdinalIgnoreCase)
    if ($at -lt 0) { return $false }
    $line = ConvertTo-RuleText ($text.Substring(0, $at) + $repoWord + $text.Substring($at + $word.Length))
    # The rules, from the lists.
    $files = @(Join-Path $repo 'claude-code\lists\settings.user.json')
    if (-not (Test-Path -LiteralPath $files[0] -PathType Leaf)) { return $false }
    foreach ($leaf in 'settings.json', 'settings.local.json') {
        $f = Join-Path $top ('.claude\' + $leaf)
        if (Test-Path -LiteralPath $f) { $files += $f }
    }
    $repoFwd = $repo.Replace('\', '/').TrimEnd('/')
    $homeDir = if ($env:USERPROFILE) { $env:USERPROFILE.TrimEnd('\') } else { [Environment]::GetFolderPath('UserProfile') }
    $skillsFwd = (Join-Path $homeDir '.claude\skills').Replace('\', '/')
    $allowed = $false
    foreach ($f in $files) {
        $s = $null
        try { $s = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json } catch { return $false }
        if (-not $s -or -not $s.permissions) { continue }
        foreach ($r in @($s.permissions.deny) + @($s.permissions.ask)) { if ($r -and (Test-RuleHit ([string]$r) $tool $line $repoFwd $skillsFwd)) { return $false } }
        foreach ($r in @($s.permissions.allow)) { if ($r -and (Test-RuleHit ([string]$r) $tool $line $repoFwd $skillsFwd)) { $allowed = $true } }
    }
    if (-not $allowed) { return $false }
    # The same bytes, the whole of both files.
    $x = [System.IO.File]::ReadAllBytes($full)
    $y = [System.IO.File]::ReadAllBytes($mine)
    if ($x.Length -ne $y.Length) { return $false }
    return [System.Collections.StructuralComparisons]::StructuralEqualityComparer.Equals($x, $y)
}

# -- C-5.10: the documentation hosts ----------------------------------------------------------
# env.METHOD_DOC_HOSTS of the repository's lists,
# `;` between them, lower case; read as the data folders' value is read: the owner's own file
# (local/settings.own.json, Get-OwnEnvValue of data_folders.ps1) naming it, its value in place of the lists'; that
# reader missing while the own file is there: no host. Absent, empty or unreadable: no host.
function Get-DocHosts([string]$r) {
    try {
        $f = Join-Path $r 'claude-code\lists\settings.user.json'
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { return @() }
        $s = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json
        $ownValue = $null
        if (Get-Command Get-OwnEnvValue -ErrorAction SilentlyContinue) { $ownValue = Get-OwnEnvValue $r 'METHOD_DOC_HOSTS' }
        elseif (Test-Path -LiteralPath (Join-Path $r 'local\settings.own.json')) { return @() }
        if ($ownValue) { $v = $ownValue.value }
        else {
            if (-not $s.env) { return @() }
            $names = @($s.env.PSObject.Properties.Name)
            if ($names -contains 'METHOD_DOC_HOSTS') { $v = [string]$s.env.METHOD_DOC_HOSTS }
            else { return @() }
        }
        return @(($v -split ';') | ForEach-Object { $_.Trim().ToLowerInvariant() } | Where-Object { $_ })
    } catch { return @() }
}
# True when the address is http or https and its whole host is one of the hosts, capitals ignored.
function Test-DocHost([string]$url, $hosts) {
    if (-not $url -or -not @($hosts).Count) { return $false }
    $u = $null
    try { $u = [uri]$url } catch { return $false }
    if (-not $u.IsAbsoluteUri -or $u.Scheme -notin @('http', 'https')) { return $false }
    return (@($hosts) -contains $u.Host.ToLowerInvariant())
}

# C-5.15, C-4.12: what the call names of the data folders (data_folders.ps1): a data folder's call, an open
# folder's, or a path written outside them whose real place is under one. A shell call's words as the shell
# hook reads them, its git folder and verb; an edit's file alone.
$dataCall = $null
if ($null -ne $dataFolders -and (Get-Command Get-DataCall -ErrorAction SilentlyContinue)) {
    try {
        $dataOpen = @(Get-DataOpen $repo $dataFolders)
        $cwd0 = [string]$call.cwd
        $words = @()
        $git = $null
        $base0 = if ($reader) { Get-Base $cwd0 } elseif ($cwd0) { $cwd0 } else { '' }
        if ($tool -match '^(Bash|PowerShell)$') {
            if ($reader) {
                $segs0 = @(Split-Pipeline ([string]$in.command) $tool)
                foreach ($g in $segs0) { $words += @($g.args) }
                if ($segs0.Count -and (Get-Program $segs0[0].args) -eq 'git') { $git = Get-DataGitCall @(Get-Rest $segs0[0].args) $base0 }
            } else { $words = @($text -split '\s+') }
        }
        elseif ($tool -match '^(Edit|Write|MultiEdit|NotebookEdit|Read)$') {
            $p0 = if ($in.file_path) { [string]$in.file_path } elseif ($in.notebook_path) { [string]$in.notebook_path } else { '' }
            if ($p0) { $words = @($p0) }
        }
        $dataCall = Get-DataCall $text $words $base0 $dataFolders $dataOpen $git
    } catch { $dataCall = [pscustomobject]@{ data = (Test-DataFolder $text $dataFolders); open = $null; through = $false } }
}
$kind = Kind $tool $in ([string]$call.cwd)
# An open folder's call names the open folder by its path from the folder that holds the data folder, so a
# yes there never covers the rest of the data folder (C-5.15).
if ($dataCall -and $dataCall.open) {
    if ($tool -match '^(Bash|PowerShell)$') { $kind = ('{0} @ {1}' -f (($kind -split ' @ ')[0]), $dataCall.open.label) }
    elseif ($tool -match '^(Edit|Write|MultiEdit|NotebookEdit|Read)$') { $kind = ('{0} {1}' -f $tool, $dataCall.open.label) }
}
# C-7.1: a read by Read, Grep or Glob reaching a data folder (data_folders.ps1's Get-DataReadReach): never
# granted, its kind the tool and the data folder's name (`Read records`). C-7.2: a shell call naming a data
# folder by a path, or run in one (the shell hook's Get-DataShellReach): never granted. Either reader failing:
# never.
$readData = $false
if ($null -ne $dataFolders -and @($dataFolders).Count) {
    $openNow = @()
    try { $openNow = @(Get-DataOpen $repo $dataFolders) } catch { $openNow = @() }
    if ($tool -match '^(Read|Grep|Glob)$') {
        try {
            $rr = Get-DataReadReach $tool $in ([string]$call.cwd) $dataFolders $openNow
            if ($rr.data) { $kind = ('{0} {1}' -f $tool, (Split-Path -Leaf $rr.data)); $readData = $true }
            elseif ($rr.odd) { $readData = $true }
        } catch { $readData = $true }
    }
    elseif ($tool -match '^(Bash|PowerShell)$' -and $reader) {
        try {
            $sr = Get-DataShellReach $tool ([string]$in.command) ([string]$call.cwd)
            if ($sr -and $sr.data) { $readData = $true }
        } catch { $readData = $true }
    }
}
# The never list reads the call and its kind without the repository, as before the `@` part.
$baseKind = ($kind -split ' @ ')[0]
# The marker's name: the kind made a file name (cut at 80), then the start of the kind's SHA-256, so two
# kinds never share a marker (`a/b_c.ps1` and `a_b/c.ps1` stay apart). grant.ps1 writes the same names.
function Get-MarkerName([string]$k) {
    $plain = $k -replace '[^A-Za-z0-9._-]', '_'
    if ($plain.Length -gt 80) { $plain = $plain.Substring(0, 80) }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $hex = -join @($sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($k)) | Select-Object -First 8 | ForEach-Object { $_.ToString('x2') })
    return ('{0}-{1}' -f $plain, $hex)
}
$safe = Get-MarkerName $kind
$grants = Join-Path $grantsRoot 'asks'
$pending = Join-Path $grantsRoot 'pending'
$grantFile = Join-Path $grants ("{0}-{1}" -f $session, $safe)
$pendingFile = Join-Path $pending ("{0}-{1}" -f $session, $safe)
$fixed = ($text -match $never) -or ($baseKind -match $never)
# The never-kinds however written (C-5.4), read as the shell hook reads the line; that reader missing: never.
if ($tool -match '^(Bash|PowerShell)$') {
    if (-not $reader) { $fixed = $true }
    elseif (Get-NeverReason ([string]$in.command) $tool) { $fixed = $true }
}
$noData = ($null -eq $dataFolders)
if ($noData) {
    [Console]::Error.WriteLine('asks: no METHOD_DATA_FOLDERS in the lists: no prompt is granted until the value is there (an empty value names no data folder)')
    $fixed = $true
}
elseif ($dataCall) { if ($dataCall.data) { $fixed = $true } }
elseif (Test-DataFolder $text $dataFolders) { $fixed = $true }
if ($readData) { $fixed = $true }
# C-5.13: a call that deletes, moves or renames a file is asked every time; its yes covers that call only.
$once = ''
if (-not $fixed -and $tool -match '^(Bash|PowerShell)$') {
    try { $once = [string](Get-OnceReason ([string]$in.command) $tool) } catch { $once = 'a call the hook could not read' }
}

function Log([string]$verdict, [string]$note = '') {
    $dir = Join-Path $repo 'local\logs'
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $log = Join-Path $dir ("asks-{0}.log" -f $env:COMPUTERNAME)
    $where = if ($call.cwd) { Split-Path -Leaf ([string]$call.cwd) } else { '' }
    $short = if ($text.Length -gt 160) { $text.Substring(0, 160) + $ellipsis } else { $text }
    $what = if ($note) { "$kind $note" } else { $kind }
    $line = "{0} | {1} | {2} | {3} | {4}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $verdict, $where, $what, $short
    Add-Content -LiteralPath $log -Value $line -Encoding UTF8
}

if ($Grant) {
    if ($fixed -or $once) { exit 0 }
    if (Test-Path -LiteralPath $pendingFile) {
        $asked = (Get-Content -LiteralPath $pendingFile -Raw -Encoding UTF8).Trim()
        if ($asked -eq $text) {
            New-Item -ItemType Directory -Force -Path $grants | Out-Null
            Set-Content -LiteralPath $grantFile -Value (Get-Date -Format o) -Encoding UTF8
            Remove-Item -LiteralPath $pendingFile -Force
            Log 'yes'
        }
    }
    exit 0
}

# C-5.11: a builder never prompts. Where a prompt is about to happen for its call, it is refused with the
# builder's sentence, logged `refused`, and no pending marker is kept that a later yes could complete.
$builder = $false
if (Get-Command Test-BuilderCall -ErrorAction SilentlyContinue) { try { $builder = [bool](Test-BuilderCall $call) } catch { $builder = $false } }
function Write-BuilderRefusal([string]$note) {
    Log 'refused' $note
    $sentence = if ($BuilderSentence) { $BuilderSentence } else { 'This call is not part of your pass.' }
    $answer = @{ hookSpecificOutput = @{ hookEventName = 'PermissionRequest'; decision = @{ behavior = 'deny'; message = $sentence } } }
    Write-Output ($answer | ConvertTo-Json -Compress -Depth 5)
    exit 0
}

if ($fixed) {
    if ($builder) { if ($noData) { Write-BuilderRefusal 'never no METHOD_DATA_FOLDERS' } else { Write-BuilderRefusal 'never' } }
    if ($noData) { Log 'never' 'no METHOD_DATA_FOLDERS' } else { Log 'never' }; exit 0
}
# C-5.13: asked every time, whatever was granted or said yes to: no marker read, none pending, none written.
if ($once) {
    if ($builder) { Write-BuilderRefusal 'once' }
    Log 'ask' 'once'; exit 0
}
if (Test-Path -LiteralPath $grantFile) {
    # A marker grant.ps1 wrote up front starts with the word `granted`; a yes's holds only its time.
    $mark = [string](Get-Content -LiteralPath $grantFile -Raw -Encoding UTF8)
    if ($mark.StartsWith('granted')) { Log 'auto' 'granted' } else { Log 'auto' }
    $answer = @{ hookSpecificOutput = @{ hookEventName = 'PermissionRequest'; decision = @{ behavior = 'allow' } } }
    Write-Output ($answer | ConvertTo-Json -Compress -Depth 5)
    exit 0
}
# C-5.9: a pass's worktree calling its copy of a script the lists let the repository run, the same bytes.
# C-5.10: a read of the web on a documentation host the lists name.
$byClause = ''
if ($tool -match '^(Bash|PowerShell)$' -and $reader) {
    try { if (Test-WorktreeCopy $tool ([string]$in.command) ([string]$call.cwd)) { $byClause = 'worktree' } } catch { $byClause = '' }
}
elseif ($tool -eq 'WebFetch') {
    try { if (Test-DocHost ([string]$in.url) (Get-DocHosts $repo)) { $byClause = 'docs' } } catch { $byClause = '' }
}
if ($byClause) {
    Log 'auto' $byClause
    $answer = @{ hookSpecificOutput = @{ hookEventName = 'PermissionRequest'; decision = @{ behavior = 'allow' } } }
    Write-Output ($answer | ConvertTo-Json -Compress -Depth 5)
    exit 0
}
if ($builder) { Write-BuilderRefusal '' }
New-Item -ItemType Directory -Force -Path $pending | Out-Null
Set-Content -LiteralPath $pendingFile -Value $text -Encoding UTF8
Log 'ask'
exit 0
