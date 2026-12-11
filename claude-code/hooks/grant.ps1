<#
.SYNOPSIS
    Grant a pass's asks up front: write the session's grant markers for the kinds a brief announced.

.DESCRIPTION
    Writes, for each kind given, the marker the asks hook (asks.ps1) writes after the owner's yes,
    so the hook lets a call of that kind through as `auto`, logged `<kind> granted`. A kind has the
    hook's shape: `PowerShell git push @ method`, `Bash cargo test @ app`, `Edit method/page`,
    a script by its path from the repository's root (`PowerShell powershell method/gate/verify.ps1 @
    method`); a script given by its file name alone (the old form) is refused with one line that
    says the new one, unless the file stands at the root of the repository the kind names (its file
    name is then its path from the root: `PowerShell powershell check.ps1 @ <repo>`, a worktree's
    folder name counting as its repository). The never-kinds are read by the shell hook's reader too (Get-NeverReason,
    one_command.ps1 -Lib beside this script: cmd, powershell -Command, bash -c, env, xargs, nohup,
    pwsh, py ..., grant.ps1 itself); that reader missing, nothing is granted.
    The session: -Session, else $env:CLAUDE_SESSION_ID, else $env:CLAUDE_CODE_SESSION_ID (the id
    Claude Code sets in its shells, the one its hooks receive as session_id); none -> it says so and
    exits 1, granting nothing. Refused, one line each, never written: a kind whose call deletes, moves
    or renames a file, or runs the disk skill's prune.ps1 (C-5.13, Get-OnceReason of the same reader); a never-kind (the list
    `$never` of asks.ps1, read from that file, and a kind naming a data folder of the lists'
    `env.METHOD_DATA_FOLDERS`, the owner's own file's value first (C-5.14), data_folders.ps1 beside it; the value absent: nothing granted, one
    line, exit 1), a kind naming an open folder of a data folder (`env.METHOD_DATA_OPEN`, by its
    label `records/dev/notes` or its path, C-5.15), WebFetch, and an edit kind (Edit, Write, MultiEdit,
    NotebookEdit) of a row whose `edits` is `locked`, or of a repository whose table is
    not found (the repository is looked for by its name beside this one, or as a worktree of
    one); any refusal -> exit 1. An edit kind of a row whose `edits` is `ask` is granted (C-5.12):
    besides the asks hook's marker, the one the edit guard writes after a yes for that row
    (method-grants\edits-<the folder holding the table>\<session>-<the row's name>), so the row is
    silent for the session, a builder's edits included. The script itself is in the ask list on both shells: every run is
    the owner's yes. The markers live under %LOCALAPPDATA%\method-grants\asks, a folder the shell
    hook and the edit guard refuse to write, and die with the session, as a yes's do.
    Run by the agent on the owner's yes at a pass's launch (claude-code/skills/method/builders.md).

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File <the repository>/claude-code/hooks/grant.ps1 -Kinds "PowerShell git status @ method","PowerShell cargo test @ app"

    The repository is found from this script's own folder by repo_root.ps1 beside it (Get-HookRepo,
    as the hooks find theirs); none found: one line, exit 1, nothing granted.
#>
param(
    [string[]]$Kinds,
    [string]$Session,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$More
)
$ErrorActionPreference = 'Stop'

if (-not $Session) { $Session = $env:CLAUDE_SESSION_ID }
if (-not $Session) { $Session = $env:CLAUDE_CODE_SESSION_ID }
if (-not $Session) {
    Write-Output 'grant: no session id (-Session, CLAUDE_SESSION_ID or CLAUDE_CODE_SESSION_ID); nothing granted'
    exit 1
}

# The kinds: several arguments, or one argument holding them comma-separated (powershell -File
# hands a comma list over as one string).
$list = @()
foreach ($k in @($Kinds) + @($More)) {
    foreach ($one in ([string]$k -split ',')) {
        $one = ($one -replace '\s+', ' ').Trim()
        if ($one -and $one -ne '-Kinds') { $list += $one }
    }
}
if ($list.Count -eq 0) {
    Write-Output 'grant: no kind given; nothing granted'
    exit 1
}

# The never list is asks.ps1's own line, one source for both scripts.
$asks = Join-Path $PSScriptRoot 'asks.ps1'
$never = $null
foreach ($line in Get-Content -LiteralPath $asks -Encoding UTF8) {
    if ($line -match "^\`$never = '(.+)'\s*$") { $never = $Matches[1]; break }
}
if (-not $never) {
    Write-Output 'grant: the never list of asks.ps1 not found; nothing granted'
    exit 1
}

# The table of a repository named in an edit kind: this repository's neighbour of that name, or a
# worktree of that name under one of them.
$repo = $null
try { . (Join-Path $PSScriptRoot 'repo_root.ps1'); $repo = Get-HookRepo $PSScriptRoot } catch { $repo = $null }
if (-not $repo) {
    Write-Output 'grant: the repository of this script not found (no method/ and local/ above its folder, none named by METHOD_REPO); nothing granted'
    exit 1
}
# The data folders of the lists, as the asks hook reads them; the value absent: nothing granted.
$dataFolders = $null
try { . (Join-Path $PSScriptRoot 'data_folders.ps1'); $dataFolders = Get-DataFolders $repo } catch { $dataFolders = $null }
if ($null -eq $dataFolders) {
    Write-Output 'grant: no METHOD_DATA_FOLDERS in the lists (an empty value names no data folder); nothing granted'
    exit 1
}
# The open folders of a data folder (C-5.15): a kind naming one is refused, as a data folder's is.
$dataOpen = @()
try { if (Get-Command Get-DataOpen -ErrorAction SilentlyContinue) { $dataOpen = @(Get-DataOpen $repo $dataFolders) } } catch { $dataOpen = @() }
# The shell hook's reader of the never-kinds, loaded without running it; missing, nothing is granted.
$reader = $false
try { . (Join-Path $PSScriptRoot 'one_command.ps1') -Lib; $reader = [bool](Get-Command Get-NeverReason -ErrorAction SilentlyContinue) } catch { $reader = $false }
$ErrorActionPreference = 'Stop'
if (-not $reader) {
    Write-Output 'grant: the shell hook''s reader (one_command.ps1 beside this script) not found; nothing granted'
    exit 1
}
# A kind's tool and words, as a call: `PowerShell powershell method/gate/verify.ps1 @ method` is the run
# `powershell -File method/gate/verify.ps1`, read by the never-kinds' reader.
function Get-KindNever([string]$kind) {
    if ($kind -notmatch '^(Bash|PowerShell) (.+?)( @ .+)?$') { return '' }
    $tool = $Matches[1]; $words = $Matches[2].Trim()
    if ($words -match '^(powershell|pwsh)\s+([^-].*)$') { $words = '{0} -File {1}' -f $Matches[1], $Matches[2] }
    return (Get-NeverReason $words $tool)
}
# C-5.13: a kind whose call deletes, moves or renames a file (or runs the disk skill's prune.ps1) is asked every
# time, none granted up front; read as Get-KindNever reads a kind, by the shell hook's Get-OnceReason.
function Get-KindOnce([string]$kind) {
    if ($kind -notmatch '^(Bash|PowerShell) (.+?)( @ .+)?$') { return '' }
    $tool = $Matches[1]; $words = $Matches[2].Trim()
    if ($words -match '^(powershell|pwsh)\s+([^-].*)$') { $words = '{0} -File {1}' -f $Matches[1], $Matches[2] }
    try { return [string](Get-OnceReason $words $tool) } catch { return 'a kind the reader could not read' }
}
# The old form of a script's kind: its file name alone, no folder (C-5.2), unless the script stands at the
# root of the repository the kind names: there its file name is its path from the root, the asks hook's kind.
function Test-OldScriptKind([string]$kind) {
    if ($kind -notmatch '^(Bash|PowerShell) (.+?)( @ (.+))?$') { return $false }
    $at = if ($Matches[4]) { $Matches[4].Trim() } else { '' }
    $bare = @()
    foreach ($w in ($Matches[2] -split '\s+')) { if ($w -match '(?i)^[^\\/]+\.(ps1|psm1|sh|bash|bat|cmd|py|js|mjs|cjs|rb|pl)$') { $bare += $w } }
    if (-not $bare.Count) { return $false }
    if ($at -and (Test-RootScripts $at $bare)) { return $false }
    return $true
}
# The folders a kind's `@ <name>` can name, as the edit kinds' tables are looked for: this repository's
# neighbour of that name, or a worktree of that name under one of them (a worktree's folder name counts
# as its repository); each a repository (a .git or a status.yaml in it).
function Find-RepoFolders([string]$name) {
    $out = @()
    if (-not $name -or $name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $name -in @('.', '..')) { return $out }
    $cands = @(Join-Path $software $name)
    foreach ($d in @(Get-ChildItem -LiteralPath $software -Directory -ErrorAction SilentlyContinue)) {
        $cands += (Join-Path $d.FullName ('.claude\worktrees\' + $name))
    }
    foreach ($c in $cands) {
        if (-not (Test-Path -LiteralPath $c -PathType Container)) { continue }
        if ((Test-Path -LiteralPath (Join-Path $c '.git')) -or (Test-Path -LiteralPath (Join-Path $c 'status.yaml'))) { $out += $c }
    }
    return $out
}
# True when each script named by its file name alone is a file at the root of a repository of that name.
function Test-RootScripts([string]$name, [string[]]$files) {
    foreach ($dir in @(Find-RepoFolders $name)) {
        $all = $true
        foreach ($f in $files) { if ($f.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or -not (Test-Path -LiteralPath (Join-Path $dir $f) -PathType Leaf)) { $all = $false } }
        if ($all) { return $true }
    }
    return $false
}
function Get-MarkerName([string]$k) {
    $plain = $k -replace '[^A-Za-z0-9._-]', '_'
    if ($plain.Length -gt 80) { $plain = $plain.Substring(0, 80) }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $hex = -join @($sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($k)) | Select-Object -First 8 | ForEach-Object { $_.ToString('x2') })
    return ('{0}-{1}' -f $plain, $hex)
}
$software = Split-Path -Parent $repo
function Find-Table([string]$name) {
    # A name no folder can have names no table (C-6.8): refused as not found, never an error.
    if (-not $name -or $name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) { return $null }
    $cands = @(Join-Path $software $name)
    foreach ($d in @(Get-ChildItem -LiteralPath $software -Directory -ErrorAction SilentlyContinue)) {
        $cands += (Join-Path $d.FullName ('.claude\worktrees\' + $name))
    }
    foreach ($c in $cands) { if (Test-Path -LiteralPath (Join-Path $c 'status.yaml')) { return (Join-Path $c 'status.yaml') } }
    # A repository without a table: every file is open to the edit guard.
    foreach ($c in $cands) { if (Test-Path -LiteralPath $c -PathType Container) { return '' } }
    return $null
}
# What an edit kind names: why it may not be granted (a locked row, a table not found), or the row it
# names when that row's `edits` is `ask` (C-5.12: granted, the edit guard's own marker written), or neither.
function Get-EditPlace([string]$place) {
    $out = @{ why = ''; row = $null }
    $parts = $place.Replace('\', '/').Split('/', 2)
    $table = Find-Table $parts[0]
    if ($table -eq '') { return $out }
    if (-not $table) { $out.why = ('the table of {0} is not found (an edit is granted only where its row can be read; create the worktree first)' -f $parts[0]); return $out }
    $path = if ($parts.Count -gt 1) { $parts[1].TrimEnd('/') } else { '' }
    # The kind names the row the asks hook found for the file (the longest prefix); a kind with no
    # path covers the files under no row.
    if (-not $path) { return $out }
    $best = $null
    foreach ($line in Get-Content -LiteralPath $table -Encoding UTF8) {
        if ($line -notmatch '^\s*([A-Za-z0-9_.-]+):\s*\{(.*)\}\s*$') { continue }
        $name = $Matches[1]
        $body = $Matches[2]
        if ($body -notmatch 'path:\s*([^,}\s]+)') { continue }
        $p = $Matches[1].Trim('"', "'").Replace('\', '/').TrimEnd('/')
        if (-not $p -or $p -eq '-') { continue }
        $s = if ($body -match 'edits:\s*([A-Za-z]+)') { $Matches[1].ToLower() } else { 'open' }
        $hit = $path.Equals($p, [StringComparison]::OrdinalIgnoreCase) -or $path.StartsWith($p + '/', [StringComparison]::OrdinalIgnoreCase)
        if ($hit -and (-not $best -or $p.Length -gt $best.p.Length)) { $best = @{ p = $p; s = $s; name = $name } }
    }
    if ($best -and $best.s -eq 'locked') { $out.why = ('row {0} of {1} is locked: only the owner unlocks it, no grant covers it' -f $best.p, $parts[0]); return $out }
    # The edit guard names its marker after the folder holding the table and the row's name.
    if ($best -and $best.s -eq 'ask') { $out.row = @{ name = $best.name; path = $best.p; repo = (Split-Path -Leaf (Split-Path -Parent $table)) } }
    return $out
}

$grantsRoot = Join-Path $env:LOCALAPPDATA 'method-grants'
$grants = Join-Path $grantsRoot 'asks'
# The edit guard's marker of a yes for a row, by the session as the guard makes it a file name.
$sessionSafe = $Session -replace '[^A-Za-z0-9._-]', '_'
$refused = 0
foreach ($kind in $list) {
    $why = ''
    $askRow = $null
    $neverWhy = Get-KindNever $kind
    if ($kind -match $never) { $why = 'a never-kind, prompted every time' }
    elseif ($neverWhy) { $why = ('a never-kind ({0}), prompted every time' -f $neverWhy) }
    elseif ((Get-Command Test-DataOpenKind -ErrorAction SilentlyContinue) -and (Test-DataOpenKind $kind $dataOpen)) { $why = 'an open folder of a data folder: its calls are judged as they come, never granted up front' }
    elseif (Test-DataFolder $kind $dataFolders) { $why = 'a data folder, a never-kind, prompted every time' }
    elseif ($onceWhy = Get-KindOnce $kind) { $why = ('{0}: asked every time, the owner''s yes covers that call only, none granted up front' -f $onceWhy) }
    elseif ($kind -match '^WebFetch\b') { $why = 'a fetch of the network, prompted every time' }
    elseif (Test-OldScriptKind $kind) { $why = 'a script is named by its path from the repository''s root, never by its file name alone: write it as `PowerShell powershell method/gate/verify.ps1 @ method`' }
    elseif ($kind -match '^(Edit|Write|MultiEdit|NotebookEdit) (.+)$') {
        $placed = Get-EditPlace $Matches[2].Trim()
        $why = $placed.why
        $askRow = $placed.row
    }
    if ($why) {
        Write-Output ("refused: {0}: {1}" -f $kind, $why)
        $refused++
        continue
    }
    $safe = Get-MarkerName $kind
    New-Item -ItemType Directory -Force -Path $grants | Out-Null
    Set-Content -LiteralPath (Join-Path $grants ("{0}-{1}" -f $Session, $safe)) -Value ('granted ' + (Get-Date -Format o)) -Encoding UTF8
    if ($askRow) {
        # C-5.12: the marker the edit guard writes after a yes for that row, so the row is silent for the
        # session, a builder's edits included.
        $edits = Join-Path $grantsRoot ('edits-{0}' -f $askRow.repo)
        New-Item -ItemType Directory -Force -Path $edits | Out-Null
        Set-Content -LiteralPath (Join-Path $edits ('{0}-{1}' -f $sessionSafe, $askRow.name)) -Value ('granted ' + (Get-Date -Format o)) -Encoding UTF8
        Write-Output ("granted: {0} (session {1}; row {2} of {3}, edits ask, silent for the session)" -f $kind, $Session, $askRow.name, $askRow.repo)
        continue
    }
    Write-Output ("granted: {0} (session {1})" -f $kind, $Session)
}
if ($refused -gt 0) { exit 1 }
exit 0
