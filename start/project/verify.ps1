<#
.SYNOPSIS
    The gate of this project: the method's checks in one command, one line a check, one exit code.

.DESCRIPTION
    Runs, in order, every check below and prints one line for each (ok, note or red), then "green" or
    "red" as its last line. A red check prints the few lines that say why above its own line; the
    run goes on, so one run shows every red. A note is never red.
      1. the reviews          scripts/check_reviews.ps1 -Summary (a report, never red), then its
                              cases, scripts/test_reviews.ps1, run from a copy under
                              target/gate/reviews/checks/ (the script looks for its root two
                              folders above itself, so its scratch folder stays under target/)
      2. the method's copies  scripts/check_method.ps1, a report: ok when every copy is the same; a
                              note, never red, when a copy differs or is missing, or when no method
                              folder is found to compare with (METHOD_REPO names it when it is
                              elsewhere)
      3. the comment rule     scripts/check_comments.ps1, over the table's paths and
                              scripts/comment_paths.txt; no code file there yet: ok
      4. the scripts          every .ps1 of the project is plain ASCII and opens on a help block
      5. the clauses          every clause of a part's CONTRACT.md has one row in its VALIDATION.md; a part cut
                              in pages included: each page under its specifications/ held against its
                              own VALIDATION.md, its README.md beside it, its sections in its ten (its
                              sections 1 to 3 left alone), its steps in the matching hundred, no two pages
                              sharing a ten, the root's steps under 100, and each step cited by one of the
                              part's validations found where its number says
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

# 2. The method's copies: a report, never red. A copy that differs or is missing, and a machine without the
# method's folder, are a note on the line.
$r = Invoke-Script (Join-Path $scripts 'check_method.ps1') @()
$none = @($r.lines | Where-Object { $_ -match '^method: no canonical folder' })
$off = @($r.lines | Where-Object { $_ -match '\s(differs|missing here|missing in the method)' -and $_ -notmatch '^method ' })
$last = Get-Last $r.lines
if ($none.Count) {
    Write-Check 'note' 'method copies' ('{0}; METHOD_REPO names the method''s repository when it is elsewhere (noted, not red)' -f $last)
} elseif ($off.Count -eq 0) {
    Write-Check 'ok' 'method copies' $last
} else {
    Write-Why $off; Write-Check 'note' 'method copies' ('{0} (noted, not red)' -f $last)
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
# A part cut in pages (docs/contract_spec.md, the contract's rule 15): each folder of its specifications/ holding a
# CONTRACT.md is a page, held as a part's contract is against the VALIDATION.md beside it, with a README.md beside it
# too; past its sections 1 to 3 it stays in its ten (10 to 19 the first), its steps in the matching hundred (100 to
# 199), no two pages share a ten, the steps of the part as a whole, at its root, stay under 100, and a step cited is
# looked for where its number says.
$count = 0
$off = @()
# Each clause of a contract and its rows in a validation: the clauses counted, the ones not on one row each.
function Get-RowsOff([string] $label, [string] $contractFile, [string] $validationFile) {
    $validation = @()
    if (Test-Path -LiteralPath $validationFile) { $validation = @(Get-Content -LiteralPath $validationFile -Encoding UTF8) }
    $clauses = @(Get-Content -LiteralPath $contractFile -Encoding UTF8 | ForEach-Object { if ($_ -match '^\s*- \*\*(C-\d+\.\d+)\*\*') { $Matches[1] } })
    $bad = @()
    foreach ($c in $clauses) {
        $rows = @($validation | Where-Object { $_ -match ('^\|\s*{0}\s*\|' -f [regex]::Escape($c)) }).Count
        if ($rows -ne 1) { $bad += ('{0}/CONTRACT.md {1}: {2} row(s)' -f $label, $c, $rows) }
    }
    return [pscustomobject]@{ count = $clauses.Count; off = $bad }
}
# The steps a validation defines, by their number.
function Get-StepNumbers([string] $file) {
    if (-not (Test-Path -LiteralPath $file)) { return @() }
    return @(Get-Content -LiteralPath $file -Encoding UTF8 | ForEach-Object { if ($_ -match '^\s*[-*]\s*\[[ xX]\]\s*\*\*([HR]-(\d+))\*\*') { [pscustomobject]@{ id = $Matches[1]; num = [int] $Matches[2] } } })
}
# A page's ten (1 for 10 to 19), read off its first section or clause numbered 10 or over, and what leaves it. Its
# sections 1 to 3 (Role, Does and does not, Depends on) open it as any contract and are left alone.
function Get-PageTen([string] $label, [string] $file) {
    $marks = @(); $fence = $false
    foreach ($l in Get-Content -LiteralPath $file -Encoding UTF8) {
        if ($l -match '^\s*```') { $fence = -not $fence; continue }
        if ($fence) { continue }
        if ($l -match '^##\s+(\d+)\.') { $marks += [pscustomobject]@{ num = [int] $Matches[1]; id = ('section ' + $Matches[1]); opening = ([int] $Matches[1] -ge 1 -and [int] $Matches[1] -le 3) } }
        foreach ($m in [regex]::Matches($l, '\*\*(C-(\d+)\.\d+)\*\*')) { $marks += [pscustomobject]@{ num = [int] $m.Groups[2].Value; id = $m.Groups[1].Value; opening = $false } }
    }
    $bad = @()
    $ten = $null
    foreach ($k in $marks) { if ($k.num -ge 10) { $ten = [int] [Math]::Floor($k.num / 10); break } }
    $named = @{}
    foreach ($k in $marks) {
        if ($k.opening) { continue }
        if (($null -ne $ten -and [Math]::Floor($k.num / 10) -eq $ten) -or $named.ContainsKey($k.num)) { continue }
        $named[$k.num] = $true
        if ($null -eq $ten) { $bad += ('{0}/CONTRACT.md: a page''s sections under 10 ({1})' -f $label, $k.id) }
        else { $bad += ('{0}/CONTRACT.md: {1} outside its ten ({2} to {3})' -f $label, $k.id, ($ten * 10), ($ten * 10 + 9)) }
    }
    return [pscustomobject]@{ ten = $ten; off = $bad }
}
# The steps a validation cites, outside a code block, a run log row and a step's own title line: each id once, in order.
function Get-StepsCited([string] $file) {
    if (-not (Test-Path -LiteralPath $file)) { return @() }
    $ids = @(); $fence = $false
    foreach ($l in Get-Content -LiteralPath $file -Encoding UTF8) {
        if ($l -match '^\s*```') { $fence = -not $fence; continue }
        if ($fence -or $l -match '^\|\s*20\d\d-\d\d-\d\d' -or $l -match '^>\s*(written|generated) by ' -or $l -match '^// ' -or $l -match '^\s*[-*]\s*\[[ xX]\]\s*\*\*[HR]-\d+\*\*') { continue }
        foreach ($m in [regex]::Matches($l, '\b([HR]-\d+)\b')) { if ($ids -notcontains $m.Groups[1].Value) { $ids += $m.Groups[1].Value } }
    }
    return $ids
}
foreach ($p in $paths) {
    $dir = Join-Path $repo $p
    $contractFile = Join-Path $dir 'CONTRACT.md'
    if (-not (Test-Path -LiteralPath $contractFile)) { continue }
    $got = Get-RowsOff $p $contractFile (Join-Path $dir 'VALIDATION.md')
    $count += $got.count; $off += $got.off
    $spec = Join-Path $dir 'specifications'
    if (-not (Test-Path -LiteralPath $spec -PathType Container)) { continue }
    $tens = @{}
    $pages = 0
    $walks = @{ 0 = (Join-Path $dir 'VALIDATION.md') }
    $walkLabel = @{ 0 = ('{0}/VALIDATION.md' -f $p) }
    $validations = @((Join-Path $dir 'VALIDATION.md'))
    $validationLabels = @(('{0}/VALIDATION.md' -f $p))
    foreach ($sd in @(Get-ChildItem -LiteralPath $spec -Directory | Sort-Object Name)) {
        $pageContract = Join-Path $sd.FullName 'CONTRACT.md'
        if (-not (Test-Path -LiteralPath $pageContract -PathType Leaf)) { continue }
        $pages++
        $label = '{0}/specifications/{1}' -f $p, $sd.Name
        $pageValidation = Join-Path $sd.FullName 'VALIDATION.md'
        if (-not (Test-Path -LiteralPath (Join-Path $sd.FullName 'README.md'))) { $off += ('{0}: no README.md beside its contract' -f $label) }
        if (-not (Test-Path -LiteralPath $pageValidation)) { $off += ('{0}: no VALIDATION.md beside its contract' -f $label) }
        $got = Get-RowsOff $label $pageContract $pageValidation
        $count += $got.count; $off += $got.off
        $pt = Get-PageTen $label $pageContract
        $off += $pt.off
        $validations += $pageValidation
        $validationLabels += ('{0}/VALIDATION.md' -f $label)
        if ($null -eq $pt.ten) { continue }
        if (-not $tens.ContainsKey($pt.ten)) { $tens[$pt.ten] = @() }
        $tens[$pt.ten] += $label
        if (-not $walks.ContainsKey($pt.ten)) { $walks[$pt.ten] = $pageValidation; $walkLabel[$pt.ten] = ('{0}/VALIDATION.md' -f $label) }
        foreach ($s in Get-StepNumbers $pageValidation) {
            if ([Math]::Floor($s.num / 100) -ne $pt.ten) { $off += ('{0}/VALIDATION.md: {1} outside its hundred ({2} to {3})' -f $label, $s.id, ($pt.ten * 100), ($pt.ten * 100 + 99)) }
        }
    }
    if (-not $pages) { continue }
    foreach ($t in @($tens.Keys | Sort-Object)) { if ($tens[$t].Count -gt 1) { $off += ('{0}: two pages share the ten {1} to {2}' -f ($tens[$t] -join ', '), ($t * 10), ($t * 10 + 9)) } }
    foreach ($s in Get-StepNumbers (Join-Path $dir 'VALIDATION.md')) {
        if ($s.num -ge 100) { $off += ('{0}/VALIDATION.md: {1} of the part as a whole numbered 100 or over' -f $p, $s.id) }
    }
    # A step cited by any validation of the part is looked for where its number says: under 100 in the frame's walk,
    # in a hundred in the walk of the page whose ten matches.
    for ($i = 0; $i -lt $validations.Count; $i++) {
        foreach ($sid in Get-StepsCited $validations[$i]) {
            $hundred = [int] [Math]::Floor(([int] ($sid -replace '^[HR]-', '')) / 100)
            if (-not $walks.ContainsKey($hundred)) { $off += ('{0}: {1} cited in the hundred of no subject ({2} to {3})' -f $validationLabels[$i], $sid, ($hundred * 100), ($hundred * 100 + 99)); continue }
            $there = @(Get-StepNumbers $walks[$hundred] | Where-Object { $_.id -eq $sid })
            if (-not $there.Count) { $off += ('{0}: {1} cited, not a step of {2}' -f $validationLabels[$i], $sid, $walkLabel[$hundred]) }
        }
    }
}
if ($off.Count -eq 0) { Write-Check 'ok' 'clauses' ('{0} clause(s), one row each' -f $count) } else { Write-Why $off 20; Write-Check 'red' 'clauses' ('{0} clause(s), {1} off' -f $count, $off.Count) }

# ---- The project's own checks: below this line, each ending on Write-Check ----
# (none yet)
# ---- end of the project's own checks ----

if ($script:red -eq 0) { Write-Host 'green'; exit 0 }
Write-Host 'red'
exit 1
