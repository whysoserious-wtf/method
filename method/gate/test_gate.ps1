<#
.SYNOPSIS
    The gate's own cases: verify.ps1 run over made-up lists of tiny steps, in a made-up repository under
    target/gate-test/, never over this repository's own checks.

.DESCRIPTION
    Makes target/gate-test/repo, a git repository of its own (main, then a branch), holding tiny steps that print a
    green line, fail with a given exit code, sleep while they hold a place, or deal three groups into slices; the
    lists that name them sit beside it, under target/gate-test/lists/, given to verify.ps1 by -List. Then:
      all green          every step run, the last line ALL GREEN, the record green, whole, in the list's order,
                         the counts summed as printed
      red among greens   every step run to its end, each red step named with its exit code or why and its
                         seconds, the last line RED, the record naming each state
      what changed       a clean branch, a file one step reads, a file no step names, a gate script, main with no
                         origin/main: which steps run, which are skipped, the last line and the record's `whole`
      the same place     two steps writing one folder never overlapping, a step writing another folder running
                         beside one of them, a step naming no place running beside none (what each wrote: its start
                         and its end)
      the list's order   the record and the printed blocks in the list's order, the step that finished first
                         listed second
      one at a time      -Jobs 1 gives the record the default gives; nothing overlaps
      slices             the slices of a made-up script summed to its whole count; slices that run a group twice red
    Ends on `gate: ALL GREEN (<n> cases)`, or the cases that failed and exit 1.

.NOTES
    Windows PowerShell 5.1. Writes under target/gate-test/ only. The source stays ASCII.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
# The script sits in method/gate/: the repository is two levels up.
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$verify = Join-Path $PSScriptRoot 'verify.ps1'
$base = Join-Path $root 'target\gate-test'
$repo = Join-Path $base 'repo'
$lists = Join-Path $base 'lists'
$utf8 = New-Object System.Text.UTF8Encoding($false)
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
[void] [IO.Directory]::CreateDirectory($repo)
[void] [IO.Directory]::CreateDirectory($lists)

$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok, [string] $got = '') {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: {0}{1}' -f $name, $(if ($got) { ' (got: ' + $got + ')' } else { '' })) }
}
function Put([string] $path, [string] $text) {
    [void] [IO.Directory]::CreateDirectory((Split-Path -Parent $path))
    [IO.File]::WriteAllText($path, $text.Replace("`r`n", "`n"), $utf8)
}
function G([string[]] $a) {
    $ErrorActionPreference = 'Continue'
    $null = & git -C $repo -c user.name=fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false -c core.autocrlf=false @a 2>&1
}
# One run of the gate on the made-up repository: its lines, its exit code, its record.
function Invoke-Gate([string] $list, [string[]] $more = @()) {
    $ErrorActionPreference = 'Continue'
    $record = Join-Path $repo 'target\gate.json'
    if (Test-Path -LiteralPath $record) { Remove-Item -LiteralPath $record -Force }
    $out = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $verify -Root $repo -List (Join-Path $lists $list) @more 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    $g = $null
    if (Test-Path -LiteralPath $record) { $g = [IO.File]::ReadAllText($record, $utf8) | ConvertFrom-Json }
    $lines = @($out | Where-Object { $_.Trim() })
    $lastLine = if ($lines.Count) { $lines[$lines.Count - 1] } else { '' }
    return [pscustomobject] @{ code = $code; lines = $out; last = $lastLine; gate = $g }
}
# The record's states, in its order: "name=state", joined.
function Get-States($g) { if (-not $g) { return '' }; return (@($g.steps | ForEach-Object { '{0}={1}' -f $_.name, $_.state }) -join ',') }
# The record without its moment and its seconds: what a run says, whatever its pace.
function Get-Shape($g) {
    if (-not $g) { return '' }
    return ('{0}|{1}|{2}|{3}' -f $g.state, $g.whole, (@($g.steps | ForEach-Object { '{0}={1}:{2}' -f $_.name, $_.state, $_.why }) -join ','), $g.tests)
}
# What a writing step wrote: its start and its end, in ticks.
function Get-Span([string] $place, [string] $name) {
    $f = Join-Path $repo ('{0}\{1}.txt' -f $place, $name)
    if (-not (Test-Path -LiteralPath $f)) { return $null }
    $p = ([IO.File]::ReadAllText($f)).Trim() -split ' '
    return [pscustomobject] @{ start = [int64] $p[0]; end = [int64] $p[1] }
}
function Test-Overlap($x, $y) { return ($x -and $y -and $x.start -lt $y.end -and $y.start -lt $x.end) }
function Clear-Spans { foreach ($d in 'shared', 'other', 'alone', 'slow', 'fast') { $p = Join-Path $repo ('target\' + $d); if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force } } }

# -- the made-up repository: its tiny steps, its files, main then a branch -------------------------------------------
Put (Join-Path $repo 'steps\green.ps1') @'
param([string] $Name, [int] $Cases = 1, [switch] $Mute)
if ($Mute) { Write-Output 'nothing counted' } else { Write-Output ('{0}: ALL GREEN ({1} cases)' -f $Name, $Cases) }
exit 0
'@
Put (Join-Path $repo 'steps\red.ps1') @'
param([string] $Name, [int] $Code = 1)
Write-Output ('{0}: a case failed' -f $Name)
exit $Code
'@
Put (Join-Path $repo 'steps\write.ps1') @'
param([string] $Place, [string] $Name, [int] $Ms = 2500)
$dir = Join-Path (Split-Path -Parent $PSScriptRoot) $Place
[void] [IO.Directory]::CreateDirectory($dir)
$start = [DateTime]::UtcNow.Ticks
Start-Sleep -Milliseconds $Ms
$end = [DateTime]::UtcNow.Ticks
[IO.File]::WriteAllText((Join-Path $dir ($Name + '.txt')), ('{0} {1}' -f $start, $end))
Write-Output ('{0}: ALL GREEN (1 cases)' -f $Name)
exit 0
'@
Put (Join-Path $repo 'steps\slice.ps1') @'
param([int] $Slice = 0, [int] $Of = 0)
$groups = [ordered]@{ x = 2; y = 3; z = 4 }
$names = @($groups.Keys); $run = @(); $n = 0
for ($i = 0; $i -lt $names.Count; $i++) { if (-not $Of -or ($i % $Of) -eq ($Slice - 1)) { $run += $names[$i]; $n += $groups[$names[$i]] } }
if ($Of) { Write-Output ('slice {0} of {1}: {2} (of {3})' -f $Slice, $Of, ($run -join ', '), ($names -join ', ')) }
Write-Output ('sliced: ALL GREEN ({0} cases)' -f $n)
exit 0
'@
Put (Join-Path $repo 'src\a.txt') "a`n"
Put (Join-Path $repo 'src\b.txt') "b`n"
Put (Join-Path $repo 'method\gate\x.ps1') "# a gate script of the made-up repository`n"
Put (Join-Path $repo '.gitignore') "target/`n"
G @('init', '-q')
G @('checkout', '-q', '-b', 'main')
G @('add', '-A')
G @('commit', '-q', '-m', 'the made-up repository')
G @('checkout', '-q', '-b', 'work')

# -- the lists -------------------------------------------------------------------------------------------------------
# three: one reads src/a.txt, two reads src/b.txt, three names nothing it reads (always run)
Put (Join-Path $lists 'three.ps1') @'
$listSteps = @(
    (New-Step 'one' 'steps\green.ps1' @('-Name', 'one', '-Cases', '2') 'one' '^one: ALL GREEN \((\d+) cases\)' 'cases' -reads @('src/a.txt') -writes @())
    (New-Step 'two' 'steps\green.ps1' @('-Name', 'two', '-Cases', '3') 'two' '^two: ALL GREEN \((\d+) cases\)' 'cases' -reads @('src/b.txt') -writes @())
    (New-Step 'three' 'steps\green.ps1' @('-Name', 'three', '-Cases', '1') 'three' '^three: ALL GREEN \((\d+) cases\)' 'cases' -writes @())
)
'@
# reds: two red steps and a mute one among greens
Put (Join-Path $lists 'reds.ps1') @'
$listSteps = @(
    (New-Step 'one' 'steps\green.ps1' @('-Name', 'one', '-Cases', '2') 'one' '^one: ALL GREEN \((\d+) cases\)' 'cases' -reads @('src/') -writes @())
    (New-Step 'first red' 'steps\red.ps1' @('-Name', 'first') -reads @('src/') -writes @())
    (New-Step 'two' 'steps\green.ps1' @('-Name', 'two', '-Cases', '3') 'two' '^two: ALL GREEN \((\d+) cases\)' 'cases' -reads @('src/') -writes @())
    (New-Step 'second red' 'steps\red.ps1' @('-Name', 'second', '-Code', '3') -reads @('src/') -writes @())
    (New-Step 'mute' 'steps\green.ps1' @('-Name', 'mute', '-Mute') 'mute' '^mute: ALL GREEN \((\d+) cases\)' 'cases' -reads @('src/') -writes @())
    (New-Step 'three' 'steps\green.ps1' @('-Name', 'three', '-Cases', '1') 'three' '^three: ALL GREEN \((\d+) cases\)' 'cases' -reads @('src/') -writes @())
)
'@
# places: w1 and w2 write one folder, w3 another, w4 names no place
Put (Join-Path $lists 'places.ps1') @'
$listSteps = @(
    (New-Step 'w1' 'steps\write.ps1' @('-Place', 'target\shared', '-Name', 'w1') -reads @('src/') -writes @('target/shared'))
    (New-Step 'w2' 'steps\write.ps1' @('-Place', 'target\shared', '-Name', 'w2') -reads @('src/') -writes @('target/shared/'))
    (New-Step 'w3' 'steps\write.ps1' @('-Place', 'target\other', '-Name', 'w3') -reads @('src/') -writes @('target/other'))
    (New-Step 'w4' 'steps\write.ps1' @('-Place', 'target\alone', '-Name', 'w4', '-Ms', '1500') -reads @('src/'))
)
'@
# order: the slow step first in the list, the fast one second
Put (Join-Path $lists 'order.ps1') @'
$listSteps = @(
    (New-Step 'slow' 'steps\write.ps1' @('-Place', 'target\slow', '-Name', 'slow', '-Ms', '4000') -reads @('src/') -writes @('target/slow'))
    (New-Step 'fast' 'steps\write.ps1' @('-Place', 'target\fast', '-Name', 'fast', '-Ms', '0') -reads @('src/') -writes @('target/fast'))
)
'@
# slices: the made-up script in two slices, one count
Put (Join-Path $lists 'slices.ps1') @'
$listSteps = @(
    (New-Step 'sliced 1' 'steps\slice.ps1' @() 'sliced' '^sliced: ALL GREEN \((\d+) cases\)' 'cases' -reads @('src/') -writes @() -slice 1, 2)
    (New-Step 'sliced 2' 'steps\slice.ps1' @() 'sliced' '^sliced: ALL GREEN \((\d+) cases\)' 'cases' -reads @('src/') -writes @() -slice 2, 2)
)
'@
# twice: the first slice listed twice, the second never
Put (Join-Path $lists 'twice.ps1') @'
$listSteps = @(
    (New-Step 'sliced 1' 'steps\slice.ps1' @() 'sliced' '^sliced: ALL GREEN \((\d+) cases\)' 'cases' -reads @('src/') -writes @() -slice 1, 2)
    (New-Step 'sliced 1 again' 'steps\slice.ps1' @() 'sliced' '^sliced: ALL GREEN \((\d+) cases\)' 'cases' -reads @('src/') -writes @() -slice 1, 2)
)
'@

# -- all green -------------------------------------------------------------------------------------------------------
$r = Invoke-Gate 'three.ps1'
Case 'all green: exit 0, the last line ALL GREEN with its seconds' ($r.code -eq 0 -and $r.last -match '^ALL GREEN \(\d+ s\)$') ('exit {0}: {1}' -f $r.code, $r.last)
Case 'all green: the record green, whole, every step green in the list''s order' ($r.gate -and $r.gate.state -eq 'green' -and $r.gate.whole -eq $true -and (Get-States $r.gate) -eq 'one=green,two=green,three=green') (Get-States $r.gate)
Case 'all green: the counts as printed, in the list''s order' ($r.gate -and $r.gate.tests -eq 'one 2 cases, two 3 cases, three 1 cases') $(if ($r.gate) { $r.gate.tests } else { 'no record' })

# -- red among greens ------------------------------------------------------------------------------------------------
$r = Invoke-Gate 'reds.ps1'
$reds = $r
$lines = @($r.lines | Where-Object { $_.Trim() })
$n = $lines.Count
Case 'red among greens: exit 1, the last line RED with its seconds' ($r.code -eq 1 -and $r.last -match '^RED \(\d+ s\)$') ('exit {0}: {1}' -f $r.code, $r.last)
Case 'red among greens: the last lines name each red step, its exit code or why, its seconds' ($n -ge 4 -and $lines[$n - 4] -match '^FAILED: first red \(exit 1, \d+ s\)$' -and $lines[$n - 3] -match '^FAILED: second red \(exit 3, \d+ s\)$' -and $lines[$n - 2] -match '^FAILED: mute \(its green line was not printed, \d+ s\)$') (($lines | Select-Object -Last 4) -join ' / ')
Case 'red among greens: every step ran to its end, the greens after a red too' ((Get-States $r.gate) -eq 'one=green,first red=red,two=green,second red=red,mute=red,three=green' -and @($r.lines | Where-Object { $_ -match '^three: ALL GREEN \(1 cases\)$' }).Count -eq 1) (Get-States $r.gate)
Case 'red among greens: the record red, whole, why each red step is red' ($r.gate -and $r.gate.state -eq 'red' -and $r.gate.whole -eq $true -and (@($r.gate.steps | Where-Object { $_.state -eq 'red' } | ForEach-Object { $_.why }) -join ',') -eq 'exit 1,exit 3,its green line was not printed') (Get-Shape $r.gate)
Case 'red among greens: the counts of the green steps only' ($r.gate -and $r.gate.tests -eq 'one 2 cases, two 3 cases, three 1 cases') $(if ($r.gate) { $r.gate.tests } else { 'no record' })

# -- one at a time: the same record ----------------------------------------------------------------------------------
$r1 = Invoke-Gate 'reds.ps1' @('-Jobs', '1')
Case 'one at a time: -Jobs 1 gives the record the default gives' ((Get-Shape $r1.gate) -ne '' -and (Get-Shape $r1.gate) -eq (Get-Shape $reds.gate) -and $r1.code -eq $reds.code) ('{0} vs {1}' -f (Get-Shape $r1.gate), (Get-Shape $reds.gate))
Case 'one at a time: the same last lines but the seconds' ((@($r1.lines | Where-Object { $_ -match '^(FAILED|RED|tests)' } | ForEach-Object { $_ -replace '\d+ s\)', 's)' }) -join '/') -eq (@($reds.lines | Where-Object { $_ -match '^(FAILED|RED|tests)' } | ForEach-Object { $_ -replace '\d+ s\)', 's)' }) -join '/')) ''

# -- the checks of what changed --------------------------------------------------------------------------------------
# a clean branch: only the step that names nothing it reads
$r = Invoke-Gate 'three.ps1' @('-Changed')
Case 'what changed, a clean branch: only the step naming nothing runs, the last line not whole' ($r.code -eq 0 -and $r.last -match '^GREEN, NOT WHOLE \(1 of 3 checks, \d+ s\)$') ('exit {0}: {1}' -f $r.code, $r.last)
Case 'what changed, a clean branch: the record not whole, the others skipped' ($r.gate -and $r.gate.whole -eq $false -and (Get-States $r.gate) -eq 'one=skipped,two=skipped,three=green' -and $r.gate.tests -eq 'three 1 cases') (Get-Shape $r.gate)
# a file one step reads, committed on the branch
Put (Join-Path $repo 'src\a.txt') "a, changed`n"
G @('add', '-A')
G @('commit', '-q', '-m', 'a changed')
$r = Invoke-Gate 'three.ps1' @('-Changed')
Case 'what changed, a file one step reads, committed: that step and the one naming nothing' ($r.code -eq 0 -and $r.last -match '^GREEN, NOT WHOLE \(2 of 3 checks, \d+ s\)$' -and (Get-States $r.gate) -eq 'one=green,two=skipped,three=green') ('{0}; {1}' -f $r.last, (Get-States $r.gate))
# the other file read, changed and not staged: every step runs, the run whole
Put (Join-Path $repo 'src\b.txt') "b, changed`n"
$r = Invoke-Gate 'three.ps1' @('-Changed')
Case 'what changed, a file left unstaged counts: every step reached, the run whole, ALL GREEN' ($r.code -eq 0 -and $r.last -match '^ALL GREEN \(\d+ s\)$' -and $r.gate.whole -eq $true -and (Get-States $r.gate) -eq 'one=green,two=green,three=green') ('{0}; {1}' -f $r.last, (Get-States $r.gate))
G @('checkout', '-q', '--', 'src/b.txt')
# a file no step names, untracked: every step runs
Put (Join-Path $repo 'notes.txt') "a note`n"
$r = Invoke-Gate 'three.ps1' @('-Changed')
Case 'what changed, a file no step names: every step runs, the run whole' ($r.code -eq 0 -and $r.last -match '^ALL GREEN \(\d+ s\)$' -and $r.gate.whole -eq $true -and (Get-States $r.gate) -eq 'one=green,two=green,three=green' -and @($r.lines | Where-Object { $_ -match '^changed: every check runs \(a file no step names changed: notes\.txt\)$' }).Count -eq 1) ('{0}; {1}' -f $r.last, (Get-States $r.gate))
Remove-Item -LiteralPath (Join-Path $repo 'notes.txt') -Force
# a gate script, staged: every step runs
Put (Join-Path $repo 'method\gate\x.ps1') "# a gate script of the made-up repository, changed`n"
G @('add', '-A')
$r = Invoke-Gate 'three.ps1' @('-Changed')
Case 'what changed, a gate script staged: every step runs, the run whole' ($r.code -eq 0 -and $r.last -match '^ALL GREEN \(\d+ s\)$' -and (Get-States $r.gate) -eq 'one=green,two=green,three=green' -and @($r.lines | Where-Object { $_ -match '^changed: every check runs \(a gate script changed: method/gate/x\.ps1\)$' }).Count -eq 1) ('{0}; {1}' -f $r.last, (Get-States $r.gate))
G @('reset', '-q', '--hard', 'HEAD')
# main itself, with no origin/main: every step runs
G @('checkout', '-q', 'main')
$r = Invoke-Gate 'three.ps1' @('-Changed')
Case 'what changed, on main with no origin/main: every step runs, the run whole' ($r.code -eq 0 -and $r.last -match '^ALL GREEN \(\d+ s\)$' -and $r.gate.whole -eq $true -and @($r.lines | Where-Object { $_ -match '^changed: every check runs \(no main branch to compare with\)$' }).Count -eq 1) ('{0}; {1}' -f $r.last, (Get-States $r.gate))
G @('checkout', '-q', 'work')

# -- two steps writing one place never together ----------------------------------------------------------------------
Clear-Spans
$r = Invoke-Gate 'places.ps1' @('-Jobs', '4')
$w1 = Get-Span 'target\shared' 'w1'; $w2 = Get-Span 'target\shared' 'w2'; $w3 = Get-Span 'target\other' 'w3'; $w4 = Get-Span 'target\alone' 'w4'
$spans = ('w1 {0}-{1}, w2 {2}-{3}, w3 {4}-{5}, w4 {6}-{7}' -f $w1.start, $w1.end, $w2.start, $w2.end, $w3.start, $w3.end, $w4.start, $w4.end)
Case 'the same place: every writing step green' ($r.code -eq 0 -and $w1 -and $w2 -and $w3 -and $w4) ('exit {0}' -f $r.code)
Case 'the same place: the two steps writing one folder never overlap' ($w1 -and $w2 -and -not (Test-Overlap $w1 $w2)) $spans
Case 'the same place: a step writing another folder runs beside one of them' ((Test-Overlap $w3 $w1) -or (Test-Overlap $w3 $w2)) $spans
Case 'the same place: a step naming no place written runs beside none' ($w4 -and -not (Test-Overlap $w4 $w1) -and -not (Test-Overlap $w4 $w2) -and -not (Test-Overlap $w4 $w3)) $spans
$placesShape = Get-Shape $r.gate
Clear-Spans
$r = Invoke-Gate 'places.ps1' @('-Jobs', '1')
$w1 = Get-Span 'target\shared' 'w1'; $w2 = Get-Span 'target\shared' 'w2'; $w3 = Get-Span 'target\other' 'w3'; $w4 = Get-Span 'target\alone' 'w4'
$all = @($w1, $w2, $w3, $w4)
$apart = ($all.Count -eq 4 -and @($all | Where-Object { -not $_ }).Count -eq 0)
for ($i = 0; $i -lt 4 -and $apart; $i++) { for ($j = $i + 1; $j -lt 4; $j++) { if (Test-Overlap $all[$i] $all[$j]) { $apart = $false } } }
Case 'one at a time: -Jobs 1, no two steps overlap, the same record' ($apart -and (Get-Shape $r.gate) -eq $placesShape) ('{0} vs {1}' -f (Get-Shape $r.gate), $placesShape)

# -- the list's order, whatever finished first -----------------------------------------------------------------------
Clear-Spans
$r = Invoke-Gate 'order.ps1' @('-Jobs', '2')
$slow = Get-Span 'target\slow' 'slow'; $fast = Get-Span 'target\fast' 'fast'
$okSlow = [array]::IndexOf([string[]] $r.lines, (@($r.lines | Where-Object { $_ -match '^ok: slow ' }) | Select-Object -First 1))
$okFast = [array]::IndexOf([string[]] $r.lines, (@($r.lines | Where-Object { $_ -match '^ok: fast ' }) | Select-Object -First 1))
Case 'the list''s order: the step listed second finished first' ($slow -and $fast -and $fast.end -lt $slow.end) ''
Case 'the list''s order: the record in the list''s order' ((Get-States $r.gate) -eq 'slow=green,fast=green') (Get-States $r.gate)
Case 'the list''s order: the blocks printed in the list''s order, each whole' ($okSlow -ge 0 -and $okFast -gt $okSlow -and @($r.lines[($okSlow + 1)..($okFast)] | Where-Object { $_ -match '^slow: ' }).Count -eq 0) ('{0} {1}' -f $okSlow, $okFast)

# -- slices ----------------------------------------------------------------------------------------------------------
$whole = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'steps\slice.ps1') 2>&1 | ForEach-Object { "$_" })
$wholeCount = 0
foreach ($l in $whole) { if ($l -match '^sliced: ALL GREEN \((\d+) cases\)$') { $wholeCount = [int] $Matches[1] } }
$r = Invoke-Gate 'slices.ps1'
Case 'slices: green, their counts summed to the whole script''s count' ($r.code -eq 0 -and $wholeCount -gt 0 -and $r.gate.tests -eq ('sliced {0} cases' -f $wholeCount)) ('{0} vs {1}' -f $r.gate.tests, $wholeCount)
$r = Invoke-Gate 'twice.ps1'
Case 'slices: a group run twice and one never: the last slice red, named' ($r.code -eq 1 -and (Get-States $r.gate) -eq 'sliced 1=green,sliced 1 again=red' -and @($r.lines | Where-Object { $_ -match '^FAILED: sliced 1 again \(its slices do not cover the script: ' }).Count -eq 1) (Get-Shape $r.gate)

if ($script:failed.Count) {
    Write-Output ('gate: {0} of {1} cases failed (kept: {2})' -f $script:failed.Count, $script:cases, $base)
    exit 1
}
Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
Write-Output ('gate: ALL GREEN ({0} cases)' -f $script:cases)
exit 0
