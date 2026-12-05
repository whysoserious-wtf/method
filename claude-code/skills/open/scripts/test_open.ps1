<#
.SYNOPSIS
    The cases of open.ps1, over a made-up folder under the repository's target/open-test/.

.DESCRIPTION
    Writes a small folder (a status.yaml of three rows, a me/ with a two-file memory, a journal of three sections,
    a next page with a live and a done row, a project page with its history, a docs/STATE.md of two blocks), runs
    open.ps1 -NoPull on it, and checks each block; then the pull block without me/repositories.txt (this
    repository alone) and with two folders to pull in it, and the bracket the file gives a folder. A second folder without a table checks the exit code. Then no
    fixed folder: the repository found by each skill's repo_root.ps1 directly, through a junction (removed alone at
    the end) and from skills/ at a folder's root, the open run from each reading its own repository's memory and printing
    its folder on one line, and the five skills' pages naming no drive-letter folder. Ends on `open: ALL GREEN (<n> cases)`, or the cases that
    failed and exit 1.

.NOTES
    Windows PowerShell 5.1. Writes under target/open-test/ only.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
# The repository this skill belongs to, found from this folder (repo_root.ps1).
. (Join-Path $PSScriptRoot 'repo_root.ps1')
$repo = Get-SkillRepo $PSScriptRoot
if (-not $repo) { Write-Output 'open: the repository of this skill not found'; exit 1 }
$open = Join-Path $PSScriptRoot 'open.ps1'
$base = Join-Path $repo 'target\open-test'
# A junction a run left behind goes alone first, never through it.
$oldLink = Join-Path $base 'layouts\home\.claude\skills\open'
if (Test-Path -LiteralPath $oldLink) { [IO.Directory]::Delete($oldLink, $false) }
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
# The folder's last name is lorisse: the open reads [all] and [lorisse], never [work].
$f = Join-Path $base 'lorisse'
$bare = Join-Path $base 'bare'
function Put([string] $rel, [string] $text) {
    $full = Join-Path $f $rel
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $full) | Out-Null
    [IO.File]::WriteAllText($full, $text, $utf8)
}
New-Item -ItemType Directory -Force -Path $bare | Out-Null

Put 'status.yaml' @'
# a made-up table
parts:
  alpha:   { stage: design, edits: open, next: "alpha next one; alpha next two", last: "alpha last one; alpha last two", path: a }
  beta:    { stage: test,   edits: ask,  next: "beta next one; beta next two", last: "beta last one", path: b }
  gamma:   { stage: parked, edits: locked, next: "gamma next one", last: "gamma last one; gamma last two", path: c }
'@
Put 'me/memory/MEMORY.md' @'
- [Everywhere](everywhere.md) - read at every open [all]
- [At work](at-work.md) - read in a work project only [work]
- [Other](other.md) - read in the folders the repositories file gives the bracket other [other]
'@
Put 'me/memory/everywhere.md' "MEMORY-ALL-BODY`n"
Put 'me/memory/at-work.md' "MEMORY-WORK-BODY`n"
Put 'me/memory/other.md' "MEMORY-OTHER-BODY`n"
Put 'me/memory/pointer.md' "a pointer note`n"
Put 'me/journal/2026-01-01.md' "# 2026-01-01`n`n## Old day`nJOURNAL-OLD-FILE`n"
Put 'me/journal/2026-01-02.md' "# 2026-01-02`n`n## Section one`nJOURNAL-ONE`n`n## Section two`nJOURNAL-TWO`n`n## Section three`nJOURNAL-THREE`n"
Put 'me/next/README.md' "# next`n`n| Page | State | What |`n|---|---|---|`n| live.md | live | NEXT-LIVE |`n| gone.md | done | NEXT-DONE |`n"
$pname = ((($f -replace '\\', '/') -replace '^[A-Za-z]:/', '') -replace '/', '-') + '.md'
Put ('me/projects/' + $pname) "# the project`n`n## What it is`nPROJECT-TOP`n`n## History`nPROJECT-HISTORY`n"
Put 'docs/STATE.md' "# State`n`n## Where we stand, today`nSTATE-FIRST`n`n## Where we stood, before`nSTATE-SECOND`n"

function Run([string] $root, [string] $lorisse) {
    $prev = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = $utf8
        $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $open -Root $root -AgentRepo $lorisse -NoPull 2>&1
    } finally { [Console]::OutputEncoding = $prev }
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
# A block's lines: from its `## <name>` heading to the next block's heading (a block's text may hold `## ` lines).
$blocks = @('pull', 'came in', 'table', 'memory', 'journal', 'next', 'project', 'state', 'reviews', 'gate')
function Block($lines, [string] $name) {
    $in = $false; $got = @()
    foreach ($l in $lines) {
        if ($l -match '^## (.+)$' -and $blocks -contains $Matches[1]) { $in = ($Matches[1] -eq $name); continue }
        if ($l -match '^open: ') { $in = $false }
        if ($in) { $got += $l }
    }
    return , $got
}

$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok) {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: ' + $name) }
}
function Has($lines, [string] $s) { return [bool] (@($lines | Where-Object { $_.Contains($s) }).Count) }

$r = Run $f $f
$table = Block $r.lines 'table'
$rows = @($table | Where-Object { $_.Trim() })
Case 'the exit code is 0' ($r.code -eq 0)
Case 'the table has three lines' ($rows.Count -eq 3)
Case 'the table: the first clause of next and of last' ((Has $rows 'next: alpha next one') -and (Has $rows 'last: alpha last one') -and -not (Has $rows 'alpha next two') -and -not (Has $rows 'gamma last two'))
Case 'the table: the stage and the edits' ((Has $rows 'beta') -and (Has $rows 'test') -and (Has $rows 'locked'))
$mem = Block $r.lines 'memory'
Case 'the memory holds the [all] file' (Has $mem 'MEMORY-ALL-BODY')
Case 'the memory leaves the [work] file out' (-not (Has $mem 'MEMORY-WORK-BODY'))
Case 'the memory names the unlisted note' (Has $mem 'pointer.md')
$jour = Block $r.lines 'journal'
Case 'the journal is the last two sections of the last file' ((Has $jour 'JOURNAL-TWO') -and (Has $jour 'JOURNAL-THREE') -and -not (Has $jour 'JOURNAL-ONE') -and -not (Has $jour 'JOURNAL-OLD-FILE'))
$next = Block $r.lines 'next'
Case 'the next block keeps the live row, not the done one' ((Has $next 'NEXT-LIVE') -and -not (Has $next 'NEXT-DONE'))
$proj = Block $r.lines 'project'
Case 'the project page stops at its history' ((Has $proj 'PROJECT-TOP') -and -not (Has $proj 'PROJECT-HISTORY'))
$state = Block $r.lines 'state'
Case 'the state is the first block' ((Has $state 'STATE-FIRST') -and -not (Has $state 'STATE-SECOND'))
Case '-NoPull prints no pull line' (-not (@($r.lines | Where-Object { $_ -match '^## (pull|came in)$' -or $_ -match ': pulled, ' }).Count))
$lastLine = @($r.lines | Where-Object { $_.Trim() } | Select-Object -Last 1)
Case 'the last line is the size' ("$lastLine" -match '^open: \d+(\.\d)? k bytes printed$')
Case 'the gate block says no record' (Has (Block $r.lines 'gate') 'no gate record here')

Case 'the memory leaves the [other] file out in the agent''s folder' (-not (Has $mem 'MEMORY-OTHER-BODY'))

# A repository with no memory (no me/ in it): none of the four blocks of the memory's side, the others still there.
$plain = Join-Path $base 'plain'
New-Item -ItemType Directory -Force -Path $plain | Out-Null
$p = Run $f $plain
Case 'no memory: none of its four headings, no line about one' (-not (@($p.lines | Where-Object { $_ -match '^## (memory|journal|next|project)$' -or $_ -match 'me/(memory|journal|next|projects)' -or $_ -match 'no journal|no memory' }).Count))
Case 'no memory: the table and the state are still printed, exit 0' ($p.code -eq 0 -and (Has (Block $p.lines 'table') 'beta') -and (Has (Block $p.lines 'state') 'STATE-FIRST'))

# -- the other repositories: me/repositories.txt absent, then with two folders to pull ---------------------------
# No made-up folder holds a .git: the pull block names each one, no git call is made.
function RunPull([string] $root, [string] $lorisse) {
    $prev = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = $utf8
        $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $open -Root $root -AgentRepo $lorisse 2>&1
    } finally { [Console]::OutputEncoding = $prev }
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
$p = RunPull $f $f
$pull = Block $p.lines 'pull'
$pull = @($pull | Where-Object { $_.Trim() })
Case 'no repositories file: the open pulls this repository alone' ($p.code -eq 0 -and $pull.Count -eq 1 -and (Has $pull 'lorisse: not on this machine'))
$otherA = Join-Path $base 'other-a'
$otherB = Join-Path $base 'other-b'
New-Item -ItemType Directory -Force -Path (Join-Path $otherB 'sub'), $otherA | Out-Null
Put 'me/repositories.txt' ("# made up`n{0}`n{1} | pull, bracket other`n{2} | memory`n" -f $otherA, $otherB, (Join-Path $base 'other-c'))
$p = RunPull $f $f
$pull = Block $p.lines 'pull'
$pull = @($pull | Where-Object { $_.Trim() })
Case 'two folders to pull: this repository and both named, the one kept for the memory alone left out' ($p.code -eq 0 -and $pull.Count -eq 3 -and (Has $pull 'other-a: not on this machine') -and (Has $pull 'other-b: not on this machine') -and -not (Has $pull 'other-c'))
$o = Run (Join-Path $otherB 'sub') $f
$om = Block $o.lines 'memory'
Case 'a folder under one the file gives a bracket: the open reads that bracket''s files, not [work]' ($o.code -eq 0 -and (Has $om 'MEMORY-OTHER-BODY') -and (Has $om 'MEMORY-ALL-BODY') -and -not (Has $om 'MEMORY-WORK-BODY'))
$o = Run $otherA $f
Case 'a folder of the file without a bracket reads [work]' ($o.code -eq 0 -and (Has (Block $o.lines 'memory') 'MEMORY-WORK-BODY'))

$b = Run $bare $bare
Case 'no table: the exit code is still 0' ($b.code -eq 0)
Case 'no table: said in one line' (Has (Block $b.lines 'table') 'no status.yaml here')
Case 'no table: the size is still the last line' ("$(@($b.lines | Where-Object { $_.Trim() } | Select-Object -Last 1))" -match '^open: ')

# -- no fixed folder: a skill's script finds its repository from its own folder ---------------------------------
# Three layouts under target/open-test/layouts/: a repository (<repo>/claude-code/skills/<name>/scripts), a user
# folder whose .claude/skills/<name> is a junction to the repository's skill folder (the install's), and skills/ at
# a folder's root (<kit>/skills/<name>/scripts). Each holds its own me/ so the open shows which repository it read.
$lay = Join-Path $base 'layouts'
$src = Join-Path $lay 'repo'
$kit = Join-Path $lay 'kit'
$link = Join-Path $lay 'home\.claude\skills\open'
$srcScripts = Join-Path $src 'claude-code\skills\open\scripts'
$kitScripts = Join-Path $kit 'skills\open\scripts'
foreach ($d in $srcScripts, $kitScripts, (Join-Path $src 'method'), (Join-Path $kit 'method'), (Split-Path -Parent $link), (Join-Path $lay 'loose\scripts')) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
foreach ($d in $srcScripts, $kitScripts) { foreach ($s in 'open.ps1', 'repo_root.ps1') { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $s) -Destination $d } }
foreach ($pair in @(@($src, 'LAYOUT-REPO-BODY'), @($kit, 'LAYOUT-KIT-BODY'))) {
    $m = Join-Path $pair[0] 'me\memory'
    New-Item -ItemType Directory -Force -Path $m | Out-Null
    [IO.File]::WriteAllText((Join-Path $m 'MEMORY.md'), "- [Everywhere](everywhere.md) - read at every open [all]`n", $utf8)
    [IO.File]::WriteAllText((Join-Path $m 'everywhere.md'), $pair[1] + "`n", $utf8)
}
New-Item -ItemType Junction -Path $link -Target (Join-Path $src 'claude-code\skills\open') | Out-Null
$linkScripts = Join-Path $link 'scripts'
$wantRepo = (Resolve-Path -LiteralPath $src).Path
$wantKit = (Resolve-Path -LiteralPath $kit).Path

# The helper of each skill that carries one, the same cases.
foreach ($helper in (Join-Path $PSScriptRoot 'repo_root.ps1'), (Join-Path $repo 'claude-code\skills\disk\scripts\repo_root.ps1')) {
    $who = Split-Path -Leaf (Split-Path -Parent (Split-Path -Parent $helper))
    . $helper
    Case ('no fixed folder, ' + $who + '''s helper: the repository found directly') ((Get-SkillRepo $srcScripts) -eq $wantRepo)
    Case ('no fixed folder, ' + $who + '''s helper: the repository found through the junction') ((Get-SkillRepo $linkScripts) -eq $wantRepo)
    Case ('no fixed folder, ' + $who + '''s helper: the kit found from skills/ at its root') ((Get-SkillRepo $kitScripts) -eq $wantKit)
    Case ('no fixed folder, ' + $who + '''s helper: a folder in neither layout finds none') ($null -eq (Get-SkillRepo (Join-Path $lay 'loose\scripts')))
}

# The open itself, METHOD_REPO and its old name LORISSE_REPO unset: it reads the me/ of the repository its folder belongs to.
function RunAt([string] $script) {
    $prev = [Console]::OutputEncoding
    $saved = $env:METHOD_REPO
    $savedOld = $env:LORISSE_REPO
    try {
        [Console]::OutputEncoding = $utf8
        Remove-Item Env:\METHOD_REPO -ErrorAction SilentlyContinue
        Remove-Item Env:\LORISSE_REPO -ErrorAction SilentlyContinue
        $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script -Root $bare -NoPull 2>&1
    } finally { [Console]::OutputEncoding = $prev; if ($saved) { $env:METHOD_REPO = $saved }; if ($savedOld) { $env:LORISSE_REPO = $savedOld } }
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
$o = RunAt (Join-Path $linkScripts 'open.ps1')
Case 'no fixed folder: the open run through the junction reads its repository''s memory' ($o.code -eq 0 -and (Has (Block $o.lines 'memory') 'LAYOUT-REPO-BODY'))
Case 'no fixed folder: the open through the junction prints the repository''s real folder on one line' ([bool] (@($o.lines | Where-Object { $_ -eq ('the repository: ' + $wantRepo.Replace('\', '/')) }).Count))
$o = RunAt (Join-Path $srcScripts 'open.ps1')
Case 'no fixed folder: the open run directly reads its repository''s memory' ($o.code -eq 0 -and (Has (Block $o.lines 'memory') 'LAYOUT-REPO-BODY'))
$o = RunAt (Join-Path $kitScripts 'open.ps1')
Case 'no fixed folder: the open run from skills/ at a root reads the kit''s memory' ($o.code -eq 0 -and (Has (Block $o.lines 'memory') 'LAYOUT-KIT-BODY'))
# The junction goes alone, never through it.
[IO.Directory]::Delete($link, $false)

# The five skills' pages name no folder of a machine: a drive-letter path is a placeholder one (`C:/software/<repo>`,
# `C:\software\...`) or none.
$fixed = '(?<![A-Za-z0-9])[A-Za-z]:[\\/](?![^\s`''"]*(<|\.\.\.))'
foreach ($name in 'open', 'feedback', 'notes', 'asks', 'disk') {
    $folder = Join-Path $repo ('claude-code\skills\' + $name)
    $hits = @(Get-ChildItem -LiteralPath $folder -Recurse -File -Filter '*.md' | Select-String -Pattern $fixed | ForEach-Object { '{0}:{1}' -f $_.Filename, $_.LineNumber })
    Case ('no fixed folder: the pages of /' + $name + ' name none' + $(if ($hits.Count) { ' (' + ($hits -join ', ') + ')' } else { '' })) ($hits.Count -eq 0)
}

if ($script:failed.Count) {
    Write-Output ('open: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('open: ALL GREEN ({0} cases)' -f $script:cases)
exit 0
