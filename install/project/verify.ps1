<#
.SYNOPSIS
    The gate of this project: the method's checks in one command, one line a check, one exit code.

.DESCRIPTION
    Runs, in order, every check below and prints one line for each (ok or red), then "green" or
    "red" as its last line. A red check prints the few lines that say why above its own line; the
    run goes on, so one run shows every red.
      1. the reviews          scripts/check_reviews.ps1 -Summary (a report, never red), then its
                              cases, scripts/test_reviews.ps1, run from a copy under
                              target/gate/reviews/checks/ (the script looks for its root two
                              folders above itself, so its scratch folder stays under target/)
      2. the method's copies  scripts/check_method.ps1: red when a copy differs or is missing, or
                              when no method folder is found to compare with (LORISSE_REPO names
                              it when it is elsewhere); the table's comment lines against the
                              method's head are said on the line, never red
      3. the comment rule     scripts/check_comments.ps1, over the table's paths and
                              scripts/comment_paths.txt; no code file there yet: ok
      4. the scripts          every .ps1 of the project is plain ASCII and opens on a help block
      5. the clauses          every clause of a part's CONTRACT.md has one row in its VALIDATION.md
    Then the project's own checks, at the place marked below.

    Nothing is downloaded. Writes under target/ only.

.PARAMETER Root
    Another checkout of this project to run the gate on (a worktree). Default: the project this
    script sits in.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1

.NOTES
    Plain ASCII, Windows PowerShell 5.1 compatible. Exit code 0 = green, 1 = at least one check red.
#>
[CmdletBinding()]
param([string] $Root)

$ErrorActionPreference = 'Continue'
$repo = Split-Path -Parent $PSScriptRoot
if ($Root) { $repo = (Resolve-Path -LiteralPath $Root).Path }
$scripts = Join-Path $repo 'scripts'
Set-Location $repo
$script:red = 0

# One line a check: its verdict, its name, what it found.
function Write-Check([string] $verdict, [string] $name, [string] $said) {
    if ($verdict -eq 'red') { $script:red++ }
    Write-Host ('{0,-7} {1}: {2}' -f $verdict, $name, $said)
}

# The last lines of an output, for a red check.
function Write-Why([object[]] $lines, [int] $count = 8) {
    $text = @($lines | ForEach-Object { "$_" } | Where-Object { $_.Trim() })
    $text | Select-Object -Last $count | ForEach-Object { Write-Host ('        {0}' -f $_) }
}

# A PowerShell script, its lines and its exit code.
function Invoke-Script([string] $path, [string[]] $more) {
    $lines = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $path @more 2>&1 | ForEach-Object { "$_" })
    return [pscustomobject]@{ lines = $lines; code = $LASTEXITCODE }
}

# The last line that is not blank.
function Get-Last([object[]] $lines) {
    return (@($lines | ForEach-Object { "$_" } | Where-Object { $_.Trim() }) | Select-Object -Last 1)
}

# 1. The review report (a report, never red) and its cases, from a copy two folders deep under target/.
$r = Invoke-Script (Join-Path $scripts 'check_reviews.ps1') @('-Summary')
$report = Get-Last $r.lines
$gateDir = Join-Path $repo 'target/gate'
$stage = Join-Path $gateDir 'reviews/checks'
if (Test-Path -LiteralPath $gateDir) { Remove-Item -LiteralPath $gateDir -Recurse -Force }
New-Item -ItemType Directory -Path $stage -Force | Out-Null
foreach ($f in 'check_reviews.ps1', 'test_reviews.ps1', 'review_cases.json') {
    Copy-Item -LiteralPath (Join-Path $scripts $f) -Destination (Join-Path $stage $f)
}
$r = Invoke-Script (Join-Path $stage 'test_reviews.ps1') @()
$last = Get-Last $r.lines
if ($r.code -eq 0) { Write-Check 'ok' 'reviews' ('{0}; {1}' -f $report, $last) } else { Write-Why $r.lines; Write-Check 'red' 'reviews' ('{0}; {1}' -f $report, $last) }

# 2. The method's copies: every one the same.
$r = Invoke-Script (Join-Path $scripts 'check_method.ps1') @()
$none = @($r.lines | Where-Object { $_ -match '^method: no canonical folder' })
$off = @($r.lines | Where-Object { $_ -match '\s(differs|missing here|missing in the method)' -and $_ -notmatch '^method ' })
$table = @($off | Where-Object { $_ -match '^status\.yaml\s' })
$off = @($off | Where-Object { $_ -notmatch '^status\.yaml\s' })
$last = Get-Last $r.lines
if ($table.Count) { $last = '{0}; status.yaml''s comment lines differ from the method''s head (noted, not red)' -f $last }
if ($none.Count) {
    Write-Check 'red' 'method copies' ('{0}; set LORISSE_REPO to the method''s repository' -f $last)
} elseif ($off.Count -eq 0 -and $r.code -eq 0) {
    Write-Check 'ok' 'method copies' $last
} else {
    Write-Why $off; Write-Check 'red' 'method copies' $last
}

# 3. The short-comment rule; a project with no code file yet has nothing to sweep.
$r = Invoke-Script (Join-Path $scripts 'check_comments.ps1') @()
$last = Get-Last $r.lines
if ($r.code -eq 0) {
    Write-Check 'ok' 'comment rule' $last
} elseif ($last -match '^comment rule: no code file') {
    Write-Check 'ok' 'comment rule' 'no code file under the swept paths yet'
} else {
    Write-Why $r.lines; Write-Check 'red' 'comment rule' $last
}

# 4. The scripts: plain ASCII, a help block on top.
$ps = @(Get-ChildItem -LiteralPath $repo -Recurse -File -Filter '*.ps1' -Force | Where-Object { $_.FullName.Substring($repo.Length) -notmatch '^[\\/](target|\.git|\.claude[\\/]worktrees)([\\/]|$)' })
$off = @()
foreach ($f in $ps) {
    $bytes = [IO.File]::ReadAllBytes($f.FullName)
    $ascii = -not ($bytes | Where-Object { $_ -gt 127 } | Select-Object -First 1)
    $text = [IO.File]::ReadAllText($f.FullName)
    $help = $text.TrimStart().StartsWith('<#') -and ($text -match '\.SYNOPSIS')
    if (-not $ascii) { $off += ('{0}: not plain ASCII' -f $f.FullName.Substring($repo.Length + 1)) }
    if (-not $help) { $off += ('{0}: no help block on top' -f $f.FullName.Substring($repo.Length + 1)) }
}
if ($off.Count -eq 0) { Write-Check 'ok' 'scripts' ('{0} .ps1 file(s), plain ASCII, each with its help block' -f $ps.Count) } else { Write-Why $off 20; Write-Check 'red' 'scripts' ('{0} finding(s)' -f $off.Count) }

# 5. The clauses: each clause of a part's contract has one row in its validation's table.
$paths = @()
$tableFile = Join-Path $repo 'status.yaml'
if (Test-Path -LiteralPath $tableFile) {
    foreach ($line in Get-Content -LiteralPath $tableFile -Encoding UTF8) {
        if ($line -notmatch '^\s*[A-Za-z0-9_.-]+:\s*\{(.*)\}\s*$') { continue }
        if ($Matches[1] -notmatch 'path:\s*([^,}\s]+)') { continue }
        $p = $Matches[1].Trim('"', "'").Replace('\', '/').TrimEnd('/')
        if ($p -and $p -ne '-' -and $paths -notcontains $p) { $paths += $p }
    }
}
$count = 0
$off = @()
foreach ($p in $paths) {
    $dir = Join-Path $repo $p
    $contractFile = Join-Path $dir 'CONTRACT.md'
    if (-not (Test-Path -LiteralPath $contractFile)) { continue }
    $validationFile = Join-Path $dir 'VALIDATION.md'
    $validation = @()
    if (Test-Path -LiteralPath $validationFile) { $validation = @(Get-Content -LiteralPath $validationFile -Encoding UTF8) }
    $clauses = @(Get-Content -LiteralPath $contractFile -Encoding UTF8 | ForEach-Object { if ($_ -match '^\s*- \*\*(C-\d+\.\d+)\*\*') { $Matches[1] } })
    foreach ($c in $clauses) {
        $count++
        $rows = @($validation | Where-Object { $_ -match ('^\|\s*{0}\s*\|' -f [regex]::Escape($c)) }).Count
        if ($rows -ne 1) { $off += ('{0}/CONTRACT.md {1}: {2} row(s)' -f $p, $c, $rows) }
    }
}
if ($off.Count -eq 0) { Write-Check 'ok' 'clauses' ('{0} clause(s), one row each' -f $count) } else { Write-Why $off 20; Write-Check 'red' 'clauses' ('{0} clause(s), {1} off' -f $count, $off.Count) }

# ---- The project's own checks: below this line, each ending on Write-Check ----
# (none yet)
# ---- end of the project's own checks ----

if ($script:red -eq 0) { Write-Host 'green'; exit 0 }
Write-Host 'red'
exit 1
