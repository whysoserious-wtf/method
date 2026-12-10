<#
.SYNOPSIS
    The gate of this repository: the method's own checks, then the checks a tool's half lists for itself (today
    the list in claude-code/gate/steps.ps1), one exit code.

.DESCRIPTION
    The shape of the code repository's gate (one step at a time, the first red stops, the run's record in
    target/gate.json for the project page). The steps are a list, each a name, a script, its arguments and how its
    count is read; the method's are below, a tool's are read from its half when that file is there, in the same
    shape, and run after the method's. Runs, in order:
      1. page/test_page.ps1                  (the page's checks over fixtures under target/, made-up token files
                                             among them, the counter never needed; red on a non-zero exit)
      2. method/checks/check_reviews.ps1 -Summary  (a report: the review line of every document; never red)
      3. method/checks/test_reviews.ps1      (its cases, review_cases.json, over made-up repositories under
                                             target/; red on a non-zero exit)
      4. method/gate/test_history.ps1        (the history check's cases over made-up pages under
                                             target/history-test/, then check_history.ps1 over every tracked
                                             markdown file: no pass number, revision, date or quotation; red on one)
      5. method/gate/check_colours.ps1       (no colour literal in page/ outside the stylesheet's tokens; red on
                                             one; a host's copies are held by its own repository's check)
      6. start/test_new_project.ps1          (the new project's command on made-up folders under
                                             target/new-project-test/, the project's own gate run there; red on a
                                             non-zero exit)
      7. method/gate/test_pages.ps1 -Kind counts    (no literal count in a page: its cases under
                                             target/pages-test/, then check_pages.ps1; red on one)
      8. method/gate/test_pages.ps1 -Kind paths     (every backticked path of a page is there)
      9. method/gate/test_pages.ps1 -Kind coverage  (each CONTRACT's clauses have their rows in its VALIDATION,
                                             every step cited is there, none ticked)
     10. method/gate/check_halves.ps1        (its cases under target/halves-test/, then the method's half read:
                                             nothing there loads, runs or needs a file of a tool's half, and no file
                                             there names a tool; red on one)
     11. method/gate/test_scripts.ps1        (every script read as Windows PowerShell 5.1 reads it and opening on
                                             its help block: its cases under target/scripts-test/, then
                                             check_scripts.ps1 over the repository's scripts; red on one finding)
     then the steps claude-code/gate/steps.ps1 lists, when the file is there (its own help says which); without
     it, the method's steps alone.
    Steps 4, 7 to 9 and 10 read every file git tracks in the repository but local/ and target/
    (method/gate/pages_lib.ps1).

    The record carries `tests`, one line built from what the counting steps print, in the shape
    "page <n> checks, review cases <n> checks, ..." (the numbers parsed, never typed).

.PARAMETER Quick
    Kept for the shape of the gate: here every step takes seconds, so -Quick skips nothing; the
    run is recorded as quick.

.PARAMETER Root
    Another checkout of this repository to run the gate on (a worktree): its own copies are
    called, its target/gate.json is written. Default: the repository this script sits in.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1 -Root .claude/worktrees/x

.NOTES
    Windows PowerShell 5.1 compatible. Exit code 0 = all green, 1 = the first failing step (its
    name is printed last).
#>
[CmdletBinding()]
param(
    [switch] $Quick,
    [string] $Root
)

$ErrorActionPreference = 'Continue'
# The script sits in method/gate/: the repository is two levels up.
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
Set-Location $repoRoot

$script:steps = New-Object System.Collections.ArrayList
$script:captured = $null
$script:tests = [ordered]@{}
function Write-Gate {
    param([string] $State)
    $gate = [ordered]@{
        state   = $State
        at      = (Get-Date).ToString('yyyy-MM-dd HH:mm')
        seconds = [int][Math]::Round($total.Elapsed.TotalSeconds)
        quick   = [bool] $Quick
        steps   = @($script:steps)
    }
    # The counts of the counting steps as one line the project page prints: "page <n> checks, ...".
    if ($script:tests.Count) {
        $gate['tests'] = (@($script:tests.Keys | ForEach-Object { '{0} {1}' -f $_, $script:tests[$_] }) -join ', ')
    }
    $dir = Join-Path $repoRoot 'target'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    [IO.File]::WriteAllText((Join-Path $dir 'gate.json'), ($gate | ConvertTo-Json -Depth 4), (New-Object System.Text.UTF8Encoding($false)))
}

function Stop-Red {
    param([string] $Name, [string] $Why, [int] $Seconds)
    [void] $script:steps.Add([ordered]@{ name = $Name; state = 'red'; seconds = $Seconds })
    Write-Host ""
    Write-Host ("FAILED: {0} ({1}, {2:n0} s)" -f $Name, $Why, $Seconds) -ForegroundColor Red
    $total.Stop()
    Write-Gate -State 'red'
    exit 1
}

function Write-Banner {
    param([string] $Name, [string] $Line)
    Write-Host ""
    Write-Host ("=" * 78)
    Write-Host ("  {0}" -f $Name)
    Write-Host ("  > {0}" -f $Line)
    Write-Host ("=" * 78)
}

# One step = one script in its own process. `$LASTEXITCODE` is the verdict; with -Capture its
# printed lines are kept for the counts (and still shown).
function Invoke-Step {
    param(
        [string]   $Name,
        [string]   $Script,
        [string[]] $Arguments = @(),
        [switch]   $Capture
    )
    $all = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $Script) + $Arguments
    Write-Banner -Name $Name -Line ('powershell ' + ($all -join ' '))
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $script:captured = New-Object System.Collections.ArrayList
    if ($Capture) {
        & powershell @all 2>&1 | ForEach-Object { $t = "$_"; Write-Host $t; [void] $script:captured.Add($t) }
    } else {
        & powershell @all
    }
    $code = $LASTEXITCODE
    $sw.Stop()
    $seconds = [int][Math]::Round($sw.Elapsed.TotalSeconds)
    if ($code -ne 0) { Stop-Red -Name $Name -Why ('exit {0}' -f $code) -Seconds $seconds }
    [void] $script:steps.Add([ordered]@{ name = $Name; state = 'green'; seconds = $seconds })
    Write-Host ("ok: {0} ({1:n0} s)" -f $Name, $sw.Elapsed.TotalSeconds) -ForegroundColor Green
}

# A count off a captured line, or red when the line is not there.
function Read-Count {
    param([string] $Name, [string] $Pattern)
    foreach ($l in $script:captured) { if ($l -match $Pattern) { return [int] $Matches[1] } }
    $last = $script:steps[$script:steps.Count - 1]
    $script:steps.RemoveAt($script:steps.Count - 1)
    Stop-Red -Name $Name -Why 'its green line was not printed' -Seconds $last.seconds
}

# A step: `name` as the record names it; `script` from the repository's root; `args` its arguments, `<root>` standing
# for the repository the gate runs on; `count` the key of the record's `tests` (empty: no count read), `pattern` the
# green line its count is read off (its first group), `unit` the word after the count.
function New-Step([string] $name, [string] $script, [string[]] $arguments = @(), [string] $count = '', [string] $pattern = '', [string] $unit = '') {
    return [pscustomobject] @{ name = $name; script = $script; args = $arguments; count = $count; pattern = $pattern; unit = $unit }
}

# The method's own checks, in their order.
$methodSteps = @(
    (New-Step 'page (test_page.ps1)' 'page\test_page.ps1' @() 'page' '^page: ALL GREEN \((\d+) checks\)' 'checks')
    # A report that never fails (method/README.md): which documents the owner has reviewed.
    (New-Step 'review report (check_reviews.ps1)' 'method\checks\check_reviews.ps1' @('-Summary'))
    (New-Step 'review cases (test_reviews.ps1)' 'method\checks\test_reviews.ps1' @() 'review cases' '^review cases: ALL GREEN \((\d+) checks\)' 'checks')
    # A page carries no history (method/CONTRACT.md C-8.5): the check's cases, then the check over every tracked page.
    (New-Step 'history (test_history.ps1, check_history.ps1)' 'method\gate\test_history.ps1' @('-Root', '<root>') 'history' '^history: ALL GREEN \((\d+) cases\)' 'cases')
    # The colours from the tokens: red on a literal in page/.
    (New-Step 'colours (check_colours.ps1)' 'method\gate\check_colours.ps1')
    # A new project on the method: the command on made-up folders under target/new-project-test/, the project's own gate run.
    (New-Step 'new project (test_new_project.ps1)' 'start\test_new_project.ps1' @() 'new project' '^new project: ALL GREEN \((\d+) cases\)' 'cases')
    # The pages stay true (method/CONTRACT.md section 6): no literal count, every path there, every clause covered.
    (New-Step 'pages: counts (test_pages.ps1, check_pages.ps1)' 'method\gate\test_pages.ps1' @('-Kind', 'counts', '-Root', '<root>') 'pages counts' '^pages counts: ALL GREEN \((\d+) cases\)' 'cases')
    (New-Step 'pages: paths (test_pages.ps1, check_pages.ps1)' 'method\gate\test_pages.ps1' @('-Kind', 'paths', '-Root', '<root>') 'pages paths' '^pages paths: ALL GREEN \((\d+) cases\)' 'cases')
    (New-Step 'pages: coverage (test_pages.ps1, check_pages.ps1)' 'method\gate\test_pages.ps1' @('-Kind', 'coverage', '-Root', '<root>') 'pages coverage' '^pages coverage: ALL GREEN \((\d+) cases\)' 'cases')
    # The two halves apart (method/CONTRACT.md C-5.6, C-5.7): nothing of the method's half needs a file of a tool's half, nor names a tool.
    (New-Step 'halves (check_halves.ps1)' 'method\gate\check_halves.ps1' @('-Root', '<root>') 'halves' '^halves: ALL GREEN \((\d+) cases\)' 'cases')
    # Every script read as Windows PowerShell 5.1 reads it, on its help block (method/CONTRACT.md C-5.4): the cases, then the check.
    (New-Step 'scripts (test_scripts.ps1, check_scripts.ps1)' 'method\gate\test_scripts.ps1' @('-Root', '<root>') 'scripts' '^scripts cases: ALL GREEN \((\d+) cases\)' 'cases')
)

# A tool's half lists its own checks in the same shape (method/CONTRACT.md C-5.5): read when the file is there,
# run after the method's own; without it, the method's steps alone.
$toolSteps = @()
$toolList = Join-Path $repoRoot 'claude-code\gate\steps.ps1'
if (Test-Path -LiteralPath $toolList -PathType Leaf) { . $toolList }

$total = [System.Diagnostics.Stopwatch]::StartNew()

foreach ($s in @($methodSteps) + @($toolSteps)) {
    $arguments = @($s.args | ForEach-Object { if ($_ -eq '<root>') { $repoRoot } else { $_ } })
    $file = Join-Path $repoRoot $s.script
    if ($s.count) {
        Invoke-Step -Name $s.name -Script $file -Arguments $arguments -Capture
        $script:tests[$s.count] = ('{0} {1}' -f (Read-Count -Name $s.name -Pattern $s.pattern), $s.unit)
    } else {
        Invoke-Step -Name $s.name -Script $file -Arguments $arguments
    }
}

$total.Stop()
Write-Gate -State 'green'
Write-Host ""
Write-Host ("tests: {0}" -f (@($script:tests.Keys | ForEach-Object { '{0} {1}' -f $_, $script:tests[$_] }) -join ', '))
Write-Host ("ALL GREEN ({0:n0} s)" -f $total.Elapsed.TotalSeconds) -ForegroundColor Green
exit 0
