<#
.SYNOPSIS
    The cases of method.ps1, over a made-up folder under the repository's target/method-test/.

.DESCRIPTION
    Writes a small folder (a status.yaml of three rows, a docs/STATE.md of two blocks, and a me/ holding what an
    agent of its own might keep there: a memory, a journal, a next page, a project page), runs method.ps1 -NoPull on
    it, and checks each block, and that nothing of me/ is printed; then the pull block without me/repositories.txt
    (this repository alone) and with two folders to pull in it. A second folder without a table checks the exit
    code. Then no fixed folder: the repository found by each skill's repo_root.ps1 directly, through a junction
    (removed alone at the end) and from skills/ at a folder's root, the open run from each printing its own
    repository's folder on one line, and the five skills' pages naming no drive-letter folder. Ends on
    `method: ALL GREEN (<n> cases)`, or the cases that failed and exit 1.

.NOTES
    Windows PowerShell 5.1. Writes under target/method-test/ only.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
# The repository this skill belongs to, found from this folder (repo_root.ps1).
. (Join-Path $PSScriptRoot 'repo_root.ps1')
$repo = Get-SkillRepo $PSScriptRoot
if (-not $repo) { Write-Output 'method: the repository of this skill not found'; exit 1 }
$open = Join-Path $PSScriptRoot 'method.ps1'
$base = Join-Path $repo 'target\method-test'
# A junction a run left behind goes alone first, never through it.
$oldLink = Join-Path $base 'layouts\home\.claude\skills\method'
if (Test-Path -LiteralPath $oldLink) { [IO.Directory]::Delete($oldLink, $false) }
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
$f = Join-Path $base 'project'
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
Put 'docs/STATE.md' "# State`n`n## Where we stand, today`nSTATE-FIRST`n`n## Where we stood, before`nSTATE-SECOND`n"
# What an agent of its own might keep under me/: the open reads none of it.
Put 'me/memory/MEMORY.md' "- [Everywhere](everywhere.md) - read at every open [all]`n"
Put 'me/memory/everywhere.md' "MEMORY-ALL-BODY`n"
Put 'me/journal/2026-01-02.md' "# 2026-01-02`n`n## Section one`nJOURNAL-ONE`n"
Put 'me/next/README.md' "# next`n`n| Page | State | What |`n|---|---|---|`n| live.md | live | NEXT-LIVE |`n"
Put 'me/projects/a-project.md' "# the project`n`n## What it is`nPROJECT-TOP`n"

function Run([string] $root, [string] $agentRepo) {
    $prev = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = $utf8
        $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $open -Root $root -AgentRepo $agentRepo -NoPull 2>&1
    } finally { [Console]::OutputEncoding = $prev }
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
# A block's lines: from its `## <name>` heading to the next block's heading (a block's text may hold `## ` lines).
$blocks = @('pull', 'came in', 'table', 'state', 'reviews', 'spend', 'gate')
function Block($lines, [string] $name) {
    $in = $false; $got = @()
    foreach ($l in $lines) {
        if ($l -match '^## (.+)$' -and $blocks -contains $Matches[1]) { $in = ($Matches[1] -eq $name); continue }
        if ($l -match '^method: ') { $in = $false }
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
$state = Block $r.lines 'state'
Case 'the state is the first block' ((Has $state 'STATE-FIRST') -and -not (Has $state 'STATE-SECOND'))
Case '-NoPull prints no pull line' (-not (@($r.lines | Where-Object { $_ -match '^## (pull|came in)$' -or $_ -match ': pulled, ' }).Count))
$heads = @($r.lines | Where-Object { $_ -match '^## ' } | ForEach-Object { $_.Substring(3) } | Where-Object { $blocks -contains $_ })
Case 'the blocks in their order: table, state, reviews, gate' (($heads -join ',') -eq 'table,state,reviews,gate')
Case 'the blocks are the project''s: nothing of an agent''s own under me/ printed, no heading of one' (-not (@($r.lines | Where-Object { $_ -match '^## (memory|journal|next|project)$' -or $_ -match 'MEMORY-ALL-BODY|JOURNAL-ONE|NEXT-LIVE|PROJECT-TOP|me/(memory|journal|next|projects)' }).Count))
$lastLine = @($r.lines | Where-Object { $_.Trim() } | Select-Object -Last 1)
Case 'the last line is the size' ("$lastLine" -match '^method: \d+(\.\d)? k bytes printed$')
Case 'the gate block says no record' (Has (Block $r.lines 'gate') 'no gate record here')

# -- the other repositories: me/repositories.txt absent, then with two folders to pull ---------------------------
# No made-up folder holds a .git: the pull block names each one, no git call is made.
function RunPull([string] $root, [string] $agentRepo) {
    $prev = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = $utf8
        $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $open -Root $root -AgentRepo $agentRepo 2>&1
    } finally { [Console]::OutputEncoding = $prev }
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
$p = RunPull $f $f
$pull = Block $p.lines 'pull'
$pull = @($pull | Where-Object { $_.Trim() })
Case 'no repositories file: the open pulls this repository alone' ($p.code -eq 0 -and $pull.Count -eq 1 -and (Has $pull 'project: not on this machine'))
$otherA = Join-Path $base 'other-a'
$otherB = Join-Path $base 'other-b'
New-Item -ItemType Directory -Force -Path $otherB, $otherA | Out-Null
Put 'me/repositories.txt' ("# made up`n{0}`n{1} | pull`n{2} | disk`n" -f $otherA, $otherB, (Join-Path $base 'other-c'))
$p = RunPull $f $f
$pull = Block $p.lines 'pull'
$pull = @($pull | Where-Object { $_.Trim() })
Case 'two folders to pull: this repository and both named, the one kept for another use left out' ($p.code -eq 0 -and $pull.Count -eq 3 -and (Has $pull 'other-a: not on this machine') -and (Has $pull 'other-b: not on this machine') -and -not (Has $pull 'other-c'))

$b = Run $bare $bare
Case 'no table: the exit code is still 0' ($b.code -eq 0)
Case 'no table: said in one line' (Has (Block $b.lines 'table') 'no status.yaml here')
Case 'no table: the size is still the last line' ("$(@($b.lines | Where-Object { $_.Trim() } | Select-Object -Last 1))" -match '^method: ')

# -- only its own scripts: a folder holding scripts named as the open's own, each leaving a file behind if run ----
# The review report and the feedback reader where a project keeps them (scripts/), where the method and a skill
# keep them, and a spend record; the open reads the folder and runs none of them, the folder its agent's repository too.
$planted = Join-Path $base 'planted'
$plantedScripts = @('scripts\check_reviews.ps1', 'scripts\read_feedback.ps1', 'method\checks\check_reviews.ps1',
    '.claude\skills\feedback\scripts\read_feedback.ps1', 'claude-code\tokens\spend_record.ps1')
foreach ($s in $plantedScripts) {
    $full = Join-Path $planted $s
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $full) | Out-Null
    $leaf = [IO.Path]::GetFileNameWithoutExtension($s)
    [IO.File]::WriteAllText($full, ("[IO.File]::WriteAllText((Join-Path `$PSScriptRoot 'ran-{0}.txt'), 'ran')`r`nWrite-Output 'PLANTED {0} ran'`r`n" -f $leaf), $utf8)
}
$pr = Run $planted $planted
$ran = @(Get-ChildItem -LiteralPath $planted -Recurse -Force -File -Filter 'ran-*.txt')
Case 'only its own scripts: none of the folder''s scripts ran, no file left behind' ($pr.code -eq 0 -and $ran.Count -eq 0 -and -not (Has $pr.lines 'PLANTED'))
$rev = Block $pr.lines 'reviews'
$rev = @($rev | Where-Object { $_.Trim() })
$revOk = ($rev.Count -eq 2 -and $rev[0] -match '^reviews: ' -and $rev[1] -match '^feedback: ')
Case 'only its own scripts: the reviews block holds the method''s report and the feedback reader''s line' $revOk
if (-not $revOk) { $rev | ForEach-Object { '    reviews block: ' + $_ } }
Case 'only its own scripts: a folder that is not the skill''s repository gets no spend block' (-not (@($pr.lines | Where-Object { $_ -eq '## spend' }).Count))

# -- no fixed folder: a skill's script finds its repository from its own folder ---------------------------------
# Three layouts under target/method-test/layouts/: a repository (<repo>/claude-code/skills/<name>/scripts), a user
# folder whose .claude/skills/<name> is a junction to the repository's skill folder (the install's), and skills/ at
# a folder's root (<kit>/skills/<name>/scripts). The open run from each prints the repository it found.
$lay = Join-Path $base 'layouts'
$src = Join-Path $lay 'repo'
$kit = Join-Path $lay 'kit'
$link = Join-Path $lay 'home\.claude\skills\method'
$srcScripts = Join-Path $src 'claude-code\skills\method\scripts'
$kitScripts = Join-Path $kit 'skills\method\scripts'
foreach ($d in $srcScripts, $kitScripts, (Join-Path $src 'method'), (Join-Path $kit 'method'), (Split-Path -Parent $link), (Join-Path $lay 'loose\scripts')) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
foreach ($d in $srcScripts, $kitScripts) { foreach ($s in 'method.ps1', 'repo_root.ps1') { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $s) -Destination $d } }
New-Item -ItemType Junction -Path $link -Target (Join-Path $src 'claude-code\skills\method') | Out-Null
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

# The open itself, METHOD_REPO and its old name LORISSE_REPO unset: it finds the repository its folder belongs to.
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
function Says($o, [string] $folder) { return [bool] (@($o.lines | Where-Object { $_ -eq ('the repository: ' + $folder.Replace('\', '/')) }).Count) }
$o = RunAt (Join-Path $linkScripts 'method.ps1')
Case 'no fixed folder: the open run through the junction exits 0' ($o.code -eq 0)
Case 'no fixed folder: the open through the junction prints the repository''s real folder on one line' (Says $o $wantRepo)
$o = RunAt (Join-Path $srcScripts 'method.ps1')
Case 'no fixed folder: the open run directly prints its repository''s folder' ($o.code -eq 0 -and (Says $o $wantRepo))
$o = RunAt (Join-Path $kitScripts 'method.ps1')
Case 'no fixed folder: the open run from skills/ at a root prints the kit''s folder' ($o.code -eq 0 -and (Says $o $wantKit))
# The junction goes alone, never through it.
[IO.Directory]::Delete($link, $false)

# The five skills' pages name no folder of a machine: a drive-letter path is a placeholder one (`C:/software/<repo>`,
# `C:\software\...`) or none.
$fixed = '(?<![A-Za-z0-9])[A-Za-z]:[\\/](?![^\s`''"]*(<|\.\.\.))'
foreach ($name in 'method', 'feedback', 'notes', 'asks', 'disk') {
    $folder = Join-Path $repo ('claude-code\skills\' + $name)
    $hits = @(Get-ChildItem -LiteralPath $folder -Recurse -File -Filter '*.md' | Select-String -Pattern $fixed | ForEach-Object { '{0}:{1}' -f $_.Filename, $_.LineNumber })
    Case ('no fixed folder: the pages of /' + $name + ' name none' + $(if ($hits.Count) { ' (' + ($hits -join ', ') + ')' } else { '' })) ($hits.Count -eq 0)
}

if ($script:failed.Count) {
    Write-Output ('method: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('method: ALL GREEN ({0} cases)' -f $script:cases)
exit 0
