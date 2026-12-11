<#
.SYNOPSIS
    The gate of this repository: the method's own checks, then the checks a tool's half lists for itself (today
    the list in claude-code/gate/steps.ps1), several at once, every check to its end, one exit code.

.DESCRIPTION
    The steps are a list, each a name, a script, its arguments, how its count is read, what it reads and where it
    writes; the method's are below, a tool's are read from its half when that file is there, in the same shape, and
    come after the method's. The method's, in the list's order:
      page/test_page.ps1                  the page's checks over fixtures under target/test_page-<process id>/
      method/checks/check_reviews.ps1 -Summary   a report: the review line of every document; never red
      method/checks/test_reviews.ps1      its cases, over made-up repositories under target/test_reviews-<id>/
      method/gate/test_history.ps1        the history check's cases under target/history-test/, then
                                          check_history.ps1 over every tracked markdown file
      method/gate/check_colours.ps1       no colour literal in page/ outside the stylesheet's tokens
      start/test_new_project.ps1          the new project's command on made-up folders, in slices: each slice
                                          its own step and its own folder, target/new-project-test-<k>-of-<n>/,
                                          their counts summed under `new project`
      method/gate/test_pages.ps1 -Kind counts, paths, coverage   three steps, each its cases under
                                          target/pages-test/<kind>/, then check_pages.ps1 over every tracked page
      method/gate/check_halves.ps1        its cases under target/halves-test/, then the method's half read
      method/gate/test_scripts.ps1        its cases under target/scripts-test/, then check_scripts.ps1 over the
                                          repository's scripts
      method/gate/test_gate.ps1           the gate's own cases, over made-up lists of tiny steps under
                                          target/gate-test/
    then the steps claude-code/gate/steps.ps1 lists, when the file is there (its own help says which); without it,
    the method's steps alone.

    Several at once (method/CONTRACT.md C-5.8): each step runs in its own process, as many at once as -Jobs says;
    two steps whose places written meet (the same folder, or one inside the other) never run together, and a step
    that names no place written runs beside none. A step's lines are kept and printed together once it and every
    step before it in the list have ended, so the output reads in the list's order; the longest steps of the last
    run start first.

    Every check to its end (C-5.1): a red step stops none of the others. The last lines name each red step, its
    exit code (or why) and its seconds; the very last line is `ALL GREEN (<s> s)` or `RED (<s> s)`.

    The checks of what changed (C-5.3), -Changed: the files changed since the branch left main (on main itself,
    since origin/main; with neither, every check runs), committed or not, staged, unstaged or untracked. A step runs
    when a file it reads changed; a step that names nothing it reads always runs; a change under method/gate/, to
    claude-code/gate/steps.ps1, or to a file no step names (a step reading the whole repository naming none),
    runs every step. The others are skipped. The very last line is `GREEN, NOT WHOLE (<n> of <m> checks, <s> s)` or
    `RED, NOT WHOLE (...)` when a step was skipped.

    A step's reads are patterns from the repository's root, forward slashes: `dir/` a folder and all under it, `*`
    within a name, `**` across folders (`**/*.md` every page, `**` the whole repository). Its places written are
    folders or files, from the root or absolute (`%TEMP%`, `%LOCALAPPDATA%` read from the environment), a `*` at
    the end standing for the rest of a name.

    A sliced script (one whose groups of cases share nothing) is listed once a slice, `-Slice <k> -Of <n>` given
    to it; each slice prints `slice <k> of <n>: <groups> (of <every group>)`, and the gate holds the slices of one
    count to running each group once, else the last slice is red.

    The record (C-5.2), target/gate.json: state, at, seconds, whole, steps (each its name, its state green, red or
    skipped, its seconds, and why for a red one, in the list's order) and tests, one line built from what the
    counting steps print, "page <n> checks, review cases <n> checks, ..." (the numbers parsed, never typed, a
    sliced script's slices summed).

.PARAMETER Changed
    Runs the checks of what changed only (C-5.3).

.PARAMETER Jobs
    How many steps at once. Default: the machine's logical processors, eight at most. 1: one after another.

.PARAMETER Root
    Another checkout of this repository to run the gate on (a worktree): its own copies are called, its
    target/gate.json is written. Default: the repository this script sits in.

.PARAMETER List
    A list of steps to run in place of the repository's own (the gate's cases use it): a script dot-sourced here,
    setting $listSteps with New-Step in the shape above, its scripts read from -Root.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1 -Changed
    powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1 -Root .claude/worktrees/x -Jobs 1

.NOTES
    Windows PowerShell 5.1 compatible. Exit code 0 = every check run green, 1 = a red one.
#>
[CmdletBinding()]
param(
    [switch] $Changed,
    [int]    $Jobs = 0,
    [string] $Root,
    [string] $List
)

$ErrorActionPreference = 'Continue'
# The script sits in method/gate/: the repository is two levels up.
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
$repoRoot = $repoRoot.TrimEnd('\')
Set-Location $repoRoot
if ($Jobs -lt 1) { $Jobs = [Math]::Min(8, [Environment]::ProcessorCount) }
if ($Jobs -lt 1) { $Jobs = 1 }
$total = [System.Diagnostics.Stopwatch]::StartNew()

# A step: `name` as the record names it; `script` from the repository's root; `arguments` its arguments, `<root>` standing
# for the repository the gate runs on; `count` the key of the record's `tests` (empty: no count read), `pattern` the
# green line its count is read off (its first group), `unit` the word after the count; `reads` the patterns of what it
# reads (none given: always run), `writes` the places it writes (none given: it runs beside no other step, an empty
# list: it writes nothing); `slice` its slice, k and n.
function New-Step([string] $name, [string] $script, [string[]] $arguments = @(), [string] $count = '', [string] $pattern = '', [string] $unit = '', [object] $reads = $null, [object] $writes = $null, [int[]] $slice = $null) {
    $a = @($arguments | Where-Object { $null -ne $_ })
    $k = 0; $n = 0
    if ($slice -and $slice.Count -eq 2) { $k = $slice[0]; $n = $slice[1]; $a += @('-Slice', [string] $k, '-Of', [string] $n) }
    [string[]] $r = @(); if ($null -ne $reads) { $r = @($reads | ForEach-Object { ([string] $_).Replace('\', '/').ToLowerInvariant() }) }
    [string[]] $w = @(); if ($null -ne $writes) { $w = @($writes | ForEach-Object { [string] $_ }) }
    return [pscustomobject] @{
        name = $name; script = $script; args = $a; count = $count; pattern = $pattern; unit = $unit
        readsKnown = ($null -ne $reads); reads = $r; writesKnown = ($null -ne $writes); writes = $w
        sliceK = $k; sliceN = $n
    }
}

if ($List) {
    $listSteps = @()
    . (Resolve-Path -LiteralPath $List).Path
    $allSteps = @($listSteps)
} else {
    # The new project's cases in slices (start/test_new_project.ps1): each slice its own folder.
    $npReads = @('start/new-project.ps1', 'start/project/', 'start/test_new_project.ps1', 'method/README.md', 'method/contract_spec.md', 'method/review_line.md', 'method/status_header.yaml', 'method/checks/')
    $npPattern = '^new project: ALL GREEN \((\d+) cases\)'
    # The method's own checks, in their order.
    $methodSteps = @(
        (New-Step 'page (test_page.ps1)' 'page\test_page.ps1' @() 'page' '^page: ALL GREEN \((\d+) checks\)' 'checks' -reads @('page/', 'method/checks/', 'method/gate/check_colours.ps1') -writes @('target/test_page-*'))
        # A report that never fails (method/README.md): which documents the owner has reviewed.
        (New-Step 'review report (check_reviews.ps1)' 'method\checks\check_reviews.ps1' @('-Summary') -reads @('**/*.md', 'status.yaml', 'method/checks/') -writes @())
        (New-Step 'review cases (test_reviews.ps1)' 'method\checks\test_reviews.ps1' @() 'review cases' '^review cases: ALL GREEN \((\d+) checks\)' 'checks' -reads @('method/checks/') -writes @('target/test_reviews-*'))
        # A page carries no history (method/CONTRACT.md C-8.5): the check's cases, then the check over every tracked page.
        (New-Step 'history (test_history.ps1, check_history.ps1)' 'method\gate\test_history.ps1' @('-Root', '<root>') 'history' '^history: ALL GREEN \((\d+) cases\)' 'cases' -reads @('**/*.md', 'method/gate/') -writes @('target/history-test'))
        # The colours from the tokens: red on a literal in page/.
        (New-Step 'colours (check_colours.ps1)' 'method\gate\check_colours.ps1' -reads @('page/', 'method/gate/') -writes @())
        # A new project on the method: the command on made-up folders, the project's own gate run; three slices.
        (New-Step 'new project (test_new_project.ps1, slice 1 of 3)' 'start\test_new_project.ps1' @() 'new project' $npPattern 'cases' -reads $npReads -writes @('target/new-project-test-1-of-3') -slice 1, 3)
        (New-Step 'new project (test_new_project.ps1, slice 2 of 3)' 'start\test_new_project.ps1' @() 'new project' $npPattern 'cases' -reads $npReads -writes @('target/new-project-test-2-of-3') -slice 2, 3)
        (New-Step 'new project (test_new_project.ps1, slice 3 of 3)' 'start\test_new_project.ps1' @() 'new project' $npPattern 'cases' -reads $npReads -writes @('target/new-project-test-3-of-3') -slice 3, 3)
        # The pages stay true (method/CONTRACT.md section 6): no literal count, every path there, every clause covered.
        (New-Step 'pages: counts (test_pages.ps1, check_pages.ps1)' 'method\gate\test_pages.ps1' @('-Kind', 'counts', '-Root', '<root>') 'pages counts' '^pages counts: ALL GREEN \((\d+) cases\)' 'cases' -reads @('**/*.md', 'method/gate/') -writes @('target/pages-test/counts'))
        (New-Step 'pages: paths (test_pages.ps1, check_pages.ps1)' 'method\gate\test_pages.ps1' @('-Kind', 'paths', '-Root', '<root>') 'pages paths' '^pages paths: ALL GREEN \((\d+) cases\)' 'cases' -reads @('**') -writes @('target/pages-test/paths'))
        (New-Step 'pages: coverage (test_pages.ps1, check_pages.ps1)' 'method\gate\test_pages.ps1' @('-Kind', 'coverage', '-Root', '<root>') 'pages coverage' '^pages coverage: ALL GREEN \((\d+) cases\)' 'cases' -reads @('**/*.md', 'method/gate/') -writes @('target/pages-test/coverage'))
        # The two halves apart (method/CONTRACT.md C-5.6, C-5.7): nothing of the method's half needs a file of a tool's half, nor names a tool.
        (New-Step 'halves (check_halves.ps1)' 'method\gate\check_halves.ps1' @('-Root', '<root>') 'halves' '^halves: ALL GREEN \((\d+) cases\)' 'cases' -reads @('method/', 'start/', 'page/', 'practices/', 'README.md', 'status.yaml') -writes @('target/halves-test'))
        # Every script read as Windows PowerShell 5.1 reads it, on its help block (method/CONTRACT.md C-5.4): the cases, then the check.
        (New-Step 'scripts (test_scripts.ps1, check_scripts.ps1)' 'method\gate\test_scripts.ps1' @('-Root', '<root>') 'scripts' '^scripts cases: ALL GREEN \((\d+) cases\)' 'cases' -reads @('**/*.ps1', 'method/gate/') -writes @('target/scripts-test'))
        # The gate's own cases (method/CONTRACT.md C-5.1 to C-5.3, C-5.8): made-up lists of tiny steps.
        (New-Step 'gate (test_gate.ps1)' 'method\gate\test_gate.ps1' @() 'gate' '^gate: ALL GREEN \((\d+) cases\)' 'cases' -reads @('method/gate/') -writes @('target/gate-test'))
    )
    # A tool's half lists its own checks in the same shape (method/CONTRACT.md C-5.5): read when the file is there,
    # run after the method's own; without it, the method's steps alone.
    $toolSteps = @()
    $toolList = Join-Path $repoRoot 'claude-code\gate\steps.ps1'
    if (Test-Path -LiteralPath $toolList -PathType Leaf) { . $toolList }
    $allSteps = @($methodSteps) + @($toolSteps)
}
$m = $allSteps.Count

# A pattern of what a step reads against a changed file, both from the root, forward slashes, small letters.
function Test-Reads([string] $pattern, [string] $path) {
    if ($pattern -eq '**') { return $true }
    if ($pattern.EndsWith('/')) { return $path.StartsWith($pattern) }
    $rx = '^' + ([regex]::Escape($pattern) -replace '\\\*\\\*/', '(.*/)?' -replace '\\\*\\\*', '.*' -replace '\\\*', '[^/]*' -replace '\\\?', '[^/]') + '$'
    return ($path -match $rx)
}

# A place written, whole: absolute, the environment's folders read, backslashes, no slash at the end, small letters.
function Get-Place([string] $place) {
    $p = [Environment]::ExpandEnvironmentVariables($place).Replace('/', '\')
    $star = $p.EndsWith('*')
    $p = $p.TrimEnd('*')
    if (-not [IO.Path]::IsPathRooted($p)) { $p = Join-Path $repoRoot $p }
    $p = $p.TrimEnd('\').ToLowerInvariant()
    if ($star) { $p += '*' }
    return $p
}
# Two places meet: the same, one inside the other, or a name's rest left open (`*`) reaching the other.
function Test-Meet([string] $x, [string] $y) {
    $xs = $x.EndsWith('*'); $ys = $y.EndsWith('*')
    $xp = $x.TrimEnd('*'); $yp = $y.TrimEnd('*')
    if ($xs -and $ys) { return ($xp.StartsWith($yp) -or $yp.StartsWith($xp)) }
    if ($xs) { return ($y.StartsWith($xp) -or $xp.StartsWith($y + '\')) }
    if ($ys) { return ($x.StartsWith($yp) -or $yp.StartsWith($x + '\')) }
    return ($x -eq $y -or $x.StartsWith($y + '\') -or $y.StartsWith($x + '\'))
}
$places = @{}
for ($i = 0; $i -lt $m; $i++) { $places[$i] = @($allSteps[$i].writes | ForEach-Object { Get-Place $_ }) }
# Two steps that may not run together: one names no place written, or a place of one meets a place of the other.
function Test-Apart([int] $i, [int] $j) {
    if (-not $allSteps[$i].writesKnown -or -not $allSteps[$j].writesKnown) { return $true }
    foreach ($x in $places[$i]) { foreach ($y in $places[$j]) { if (Test-Meet $x $y) { return $true } } }
    return $false
}

# -- which steps run -------------------------------------------------------------------------------------------------
function Get-Git([string[]] $a) {
    $out = & git -C $repoRoot -c core.quotepath=off @a 2>$null
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" } | Where-Object { $_ }) }
}
# The files changed since the branch left main (on main, since origin/main), committed or not, and the untracked
# ones; $null when there is nothing to compare with.
function Get-ChangedFiles {
    $head = Get-Git @('rev-parse', '--abbrev-ref', 'HEAD')
    if ($head.code -ne 0 -or -not $head.lines.Count) { return $null }
    $against = 'refs/heads/main'
    if ($head.lines[0] -eq 'main') { $against = 'refs/remotes/origin/main' }
    $ref = Get-Git @('rev-parse', '--verify', '-q', $against)
    if ($ref.code -ne 0 -or -not $ref.lines.Count) { return $null }
    $base = Get-Git @('merge-base', 'HEAD', $against)
    if ($base.code -ne 0 -or -not $base.lines.Count) { return $null }
    $diff = Get-Git @('diff', '--name-only', '--no-renames', $base.lines[0])
    $new = Get-Git @('ls-files', '--others', '--exclude-standard')
    if ($diff.code -ne 0 -or $new.code -ne 0) { return $null }
    return , @(@($diff.lines) + @($new.lines) | ForEach-Object { $_.Replace('\', '/').ToLowerInvariant() } | Sort-Object -Unique)
}

$toRun = @{}
for ($i = 0; $i -lt $m; $i++) { $toRun[$i] = $true }
$every = ''
if ($Changed) {
    $files = Get-ChangedFiles
    if ($null -eq $files) { $every = 'no main branch to compare with' }
    else {
        foreach ($f in $files) {
            if ($f.StartsWith('method/gate/') -or $f -eq 'claude-code/gate/steps.ps1') { $every = 'a gate script changed: ' + $f; break }
            $named = $false
            foreach ($s in $allSteps) { foreach ($r in $s.reads) { if ($r -ne '**' -and (Test-Reads $r $f)) { $named = $true; break } }; if ($named) { break } }
            if (-not $named) { $every = 'a file no step names changed: ' + $f; break }
        }
    }
    if (-not $every) {
        for ($i = 0; $i -lt $m; $i++) {
            $s = $allSteps[$i]
            if (-not $s.readsKnown) { continue }
            $hit = $false
            foreach ($f in $files) { foreach ($r in $s.reads) { if (Test-Reads $r $f) { $hit = $true; break } }; if ($hit) { break } }
            $toRun[$i] = $hit
        }
        Write-Host ('changed: {0} file(s) since the branch left main' -f @($files).Count)
    } else {
        Write-Host ('changed: every check runs ({0})' -f $every)
    }
}
$ran = @($toRun.Keys | Where-Object { $toRun[$_] }).Count
$whole = ($ran -eq $m)
Write-Host ('gate: {0} of {1} checks, {2} at once' -f $ran, $m, $Jobs)

# -- the steps, several at once --------------------------------------------------------------------------------------
# The seconds of each step at the last run, so the longest start first.
$last = @{}
$gateFile = Join-Path $repoRoot 'target\gate.json'
if (Test-Path -LiteralPath $gateFile) {
    try { foreach ($s in @(([IO.File]::ReadAllText($gateFile) | ConvertFrom-Json).steps)) { $last[[string] $s.name] = [int] $s.seconds } } catch { }
}
$exe = Join-Path $PSHOME 'powershell.exe'
$jobBlock = {
    param([string] $Where, [string] $Exe, [string[]] $All)
    Set-Location -LiteralPath $Where
    $ErrorActionPreference = 'Continue'
    & $Exe @All 2>&1 | ForEach-Object { "$_" }
    '<<gate exit {0}>>' -f $LASTEXITCODE
}

$results = @{}
$pending = New-Object System.Collections.ArrayList
$order = @(0..($m - 1) | Where-Object { $toRun[$_] } | Sort-Object @{ Expression = { $n = $allSteps[$_].name; if ($last.ContainsKey($n)) { - $last[$n] } else { 0 } } }, @{ Expression = { $_ } })
foreach ($i in $order) { [void] $pending.Add($i) }
for ($i = 0; $i -lt $m; $i++) {
    if (-not $toRun[$i]) { $results[$i] = [pscustomobject] @{ state = 'skipped'; seconds = 0; why = ''; lines = @(); code = 0 } }
}
$running = @{}
$printed = 0

function Get-CommandLine([int] $i) {
    $s = $allSteps[$i]
    $arguments = @($s.args | ForEach-Object { if ($_ -eq '<root>') { $repoRoot } else { $_ } })
    return @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $repoRoot $s.script)) + $arguments
}

function Complete-Step([int] $i) {
    $run = $running[$i]
    $run.watch.Stop()
    $lines = @(Receive-Job -Job $run.job 2>&1 | ForEach-Object { "$_" })
    $state = $run.job.State
    Remove-Job -Job $run.job -Force
    $running.Remove($i)
    $code = $null
    if ($lines.Count -and $lines[$lines.Count - 1] -match '^<<gate exit (-?\d+)>>$') {
        $code = [int] $Matches[1]
        $lines = @(if ($lines.Count -gt 1) { $lines[0..($lines.Count - 2)] })
    }
    $seconds = [int][Math]::Round($run.watch.Elapsed.TotalSeconds)
    $r = [pscustomobject] @{ state = 'green'; seconds = $seconds; why = ''; lines = $lines; code = $code; count = $null }
    $s = $allSteps[$i]
    if ($null -eq $code) { $r.state = 'red'; $r.why = ('it could not be run ({0})' -f $state) }
    elseif ($code -ne 0) { $r.state = 'red'; $r.why = ('exit {0}' -f $code) }
    elseif ($s.count) {
        foreach ($l in $lines) { if ($l -match $s.pattern) { $r.count = [int] $Matches[1]; break } }
        if ($null -eq $r.count) { $r.state = 'red'; $r.why = 'its green line was not printed' }
    }
    $results[$i] = $r
}

# The slices of one count, once its last is done: each slice as listed, each group of the script once.
function Test-Slices([int] $i) {
    $s = $allSteps[$i]
    $mates = @(0..($m - 1) | Where-Object { $allSteps[$_].count -eq $s.count -and $allSteps[$_].sliceN -gt 0 })
    if ($mates[$mates.Count - 1] -ne $i) { return }
    foreach ($j in $mates) { if ($results[$j].state -ne 'green') { return } }
    $seen = @{}; $all = $null; $why = ''
    $ks = @($mates | ForEach-Object { $allSteps[$_].sliceK } | Sort-Object)
    $ns = @($mates | ForEach-Object { $allSteps[$_].sliceN } | Sort-Object -Unique)
    if ($ns.Count -ne 1 -or ($ks -join ',') -ne ((1..$ns[0]) -join ',')) { $why = 'the slices listed are not 1 to n once each' }
    foreach ($j in $mates) {
        if ($why) { break }
        $said = @($results[$j].lines | Where-Object { $_ -match '^slice (\d+) of (\d+): (.*) \(of (.*)\)$' })
        if ($said.Count -ne 1 -or -not ($said[0] -match '^slice (\d+) of (\d+): (.*) \(of (.*)\)$') -or [int] $Matches[1] -ne $allSteps[$j].sliceK -or [int] $Matches[2] -ne $allSteps[$j].sliceN) { $why = ('{0} did not say its slice' -f $allSteps[$j].name); break }
        $groups = @($Matches[3] -split ',\s*' | Where-Object { $_ })
        $every = @($Matches[4] -split ',\s*' | Where-Object { $_ })
        if ($null -eq $all) { $all = $every } elseif (($all -join ',') -ne ($every -join ',')) { $why = 'the slices name other groups'; break }
        foreach ($g in $groups) { if ($seen.ContainsKey($g)) { $seen[$g]++ } else { $seen[$g] = 1 } }
    }
    if (-not $why) {
        $off = @($all | Where-Object { $seen[$_] -ne 1 }) + @($seen.Keys | Where-Object { $all -notcontains $_ })
        if ($off.Count) { $why = ('groups not run once: {0}' -f ($off -join ', ')) }
    }
    if ($why) { $results[$i].state = 'red'; $results[$i].why = ('its slices do not cover the script: {0}' -f $why) }
}

function Write-Block([int] $i) {
    $s = $allSteps[$i]
    $r = $results[$i]
    if ($r.state -eq 'skipped') { Write-Host ('skipped: {0} (nothing it reads changed)' -f $s.name); return }
    if ($s.sliceN -gt 0) { Test-Slices $i }
    Write-Host ''
    Write-Host ('=' * 78)
    Write-Host ('  {0}' -f $s.name)
    Write-Host ('  > powershell {0}' -f ((Get-CommandLine $i) -join ' '))
    Write-Host ('=' * 78)
    foreach ($l in $r.lines) { Write-Host $l }
    if ($r.state -eq 'green') { Write-Host ('ok: {0} ({1} s)' -f $s.name, $r.seconds) -ForegroundColor Green }
    else { Write-Host ('red: {0} ({1}, {2} s)' -f $s.name, $r.why, $r.seconds) -ForegroundColor Red }
}

while ($pending.Count -or $running.Count) {
    # Start what may start: a free place, and no step running that writes where it writes.
    foreach ($i in @($pending)) {
        if ($running.Count -ge $Jobs) { break }
        $apart = $false
        foreach ($j in @($running.Keys)) { if (Test-Apart $i $j) { $apart = $true; break } }
        if ($apart) { continue }
        $watch = [System.Diagnostics.Stopwatch]::StartNew()
        $job = Start-Job -ScriptBlock $jobBlock -ArgumentList $repoRoot, $exe, (Get-CommandLine $i)
        $running[$i] = [pscustomobject] @{ job = $job; watch = $watch }
        $pending.Remove($i)
    }
    if ($running.Count) {
        $null = Wait-Job -Job @($running.Values | ForEach-Object { $_.job }) -Any -Timeout 5
        foreach ($i in @($running.Keys)) {
            if (@('Completed', 'Failed', 'Stopped') -contains [string] $running[$i].job.State) { Complete-Step $i }
        }
    }
    # Print, in the list's order, each step whose turn has come.
    while ($printed -lt $m -and $results.ContainsKey($printed)) { Write-Block $printed; $printed++ }
}
while ($printed -lt $m) { Write-Block $printed; $printed++ }
$total.Stop()

# -- the record and the last lines -----------------------------------------------------------------------------------
$tests = [ordered]@{}
for ($i = 0; $i -lt $m; $i++) {
    $s = $allSteps[$i]; $r = $results[$i]
    if (-not $s.count -or $r.state -ne 'green' -or $null -eq $r.count) { continue }
    if ($tests.Contains($s.count)) { $tests[$s.count].n += $r.count } else { $tests[$s.count] = [pscustomobject] @{ n = $r.count; unit = $s.unit } }
}
$testsLine = (@($tests.Keys | ForEach-Object { '{0} {1} {2}' -f $_, $tests[$_].n, $tests[$_].unit }) -join ', ')
$reds = @(0..($m - 1) | Where-Object { $results[$_].state -eq 'red' })
$state = if ($reds.Count) { 'red' } else { 'green' }
$seconds = [int][Math]::Round($total.Elapsed.TotalSeconds)
$steps = @()
for ($i = 0; $i -lt $m; $i++) {
    $e = [ordered]@{ name = $allSteps[$i].name; state = $results[$i].state; seconds = $results[$i].seconds }
    if ($results[$i].state -eq 'red') { $e['why'] = $results[$i].why }
    $steps += $e
}
$gate = [ordered]@{ state = $state; at = (Get-Date).ToString('yyyy-MM-dd HH:mm'); seconds = $seconds; whole = $whole; steps = $steps }
if ($testsLine) { $gate['tests'] = $testsLine }
$dir = Join-Path $repoRoot 'target'
if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
[IO.File]::WriteAllText((Join-Path $dir 'gate.json'), ($gate | ConvertTo-Json -Depth 4), (New-Object System.Text.UTF8Encoding($false)))

Write-Host ''
if ($testsLine) { Write-Host ('tests: {0}' -f $testsLine) }
foreach ($i in $reds) { Write-Host ('FAILED: {0} ({1}, {2} s)' -f $allSteps[$i].name, $results[$i].why, $results[$i].seconds) -ForegroundColor Red }
if ($whole) {
    if ($reds.Count) { Write-Host ('RED ({0} s)' -f $seconds) -ForegroundColor Red; exit 1 }
    Write-Host ('ALL GREEN ({0} s)' -f $seconds) -ForegroundColor Green
    exit 0
}
if ($reds.Count) { Write-Host ('RED, NOT WHOLE ({0} of {1} checks, {2} s)' -f $ran, $m, $seconds) -ForegroundColor Red; exit 1 }
Write-Host ('GREEN, NOT WHOLE ({0} of {1} checks, {2} s)' -f $ran, $m, $seconds) -ForegroundColor Green
exit 0
