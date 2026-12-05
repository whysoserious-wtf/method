<#
.SYNOPSIS
    A shipped page stays true: over every markdown file the kit exports (in a repository made from the kit, every
    markdown file but me/, target/ and vscode/), one of three checks, -Kind counts, paths or coverage.

.DESCRIPTION
    counts    no literal count of what a script prints or a page lists: a number in digits before `cases`,
              `checks`, `steps`, `tests`, `calls`, `kinds`, `layers` or `files`, or in words from three to twenty
              before one of the same but `files` ("hooks: ALL GREEN (<n> cases)" with a number, "a walk of eleven steps"). A
              page says ALL GREEN and names the script. Left alone: a count whose things are named right after it
              (an opening parenthesis or a colon), the count of a coverage table's kind (`3 cases`, then a middle
              dot and the kind, as method/contract_spec.md asks), a run log row, the review line, a `// ` thread,
              a fenced code block.
    paths     every backticked path of a page is there, read as the stranger's check reads the kit's copy
              (method/gate/pages_lib.ps1, Get-PagePathMisses). Left alone: a `<!-- kit: use -->` line (the kit's
              text), a thread, a fenced code block; in the source repository, a path the export writes in the kit
              (a value of `$fromLorisse`, the kit's `me/README.md`): a page of the kit names it there.
    coverage  for each CONTRACT.md with a VALIDATION.md beside it: every clause id (`**C-n.m**`) has its row in
              the validation's tables (a row starting on the id), no row names a clause the contract lacks, no
              id has two rows; every by-hand step cited (`H-n`, outside a run log row) is a step of that page, or
              of the page a backticked `.../VALIDATION.md` before it in the same cell names; no step is defined
              twice; no step is ticked (`- [x]`): the run log is the only status.
    One line per finding: the file, the line, the kind, what was found. Ends on `pages: <kind>: <n> files read,
    nothing found`, or the findings and exit 1.

.PARAMETER Kind
    counts, paths or coverage.

.PARAMETER Root
    The repository to read. Default: the one this script sits in (two levels up).

.PARAMETER Paths
    The files to read, relative to Root, in place of the kit's list (the cases use it).

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/check_pages.ps1 -Kind coverage

.NOTES
    Windows PowerShell 5.1 compatible. Reads only. Exit 0 when nothing is found, else 1.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateSet('counts', 'paths', 'coverage')][string] $Kind,
    [string]   $Root,
    [string[]] $Paths
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
$repoRoot = $repoRoot.TrimEnd('\')
. (Join-Path $PSScriptRoot 'pages_lib.ps1')

$files = if ($Paths) { $Paths } else { Get-KitFiles $repoRoot }
if (-not $files) { Write-Host ('pages: {0}: no $fromLorisse table in start/export-kit.ps1, and no markdown file' -f $Kind); exit 1 }
$files = @($files | Where-Object { $_ -match '\.md$' } | Where-Object { Test-Path -LiteralPath (Join-Path $repoRoot $_) })

$hits = New-Object System.Collections.ArrayList
function Hit([string] $rel, [int] $n, [string] $what, [string] $text) {
    [void] $hits.Add(('  {0}:{1}: {2}: {3}' -f ($rel -replace '\\', '/'), $n, $what, $text.Trim()))
}

$words = 'three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty'
# Named right after the count (an opening parenthesis or a colon), or a coverage kind's count (a middle dot): left alone.
$named = '(?!\s*[(:' + [char] 0x00B7 + '])'
$count = '(?i)\b(\d+\s+(cases|checks|steps|tests|calls|kinds|layers|files)|(' + $words + ')\s+(cases|checks|steps|tests|calls|kinds|layers))\b' + $named

# A step's id and the page that defines it: the VALIDATION.md a backticked path names just before it in the same
# cell, else this one.
function Get-Steps([string] $file) {
    $steps = @{}
    $twice = @()
    if (-not (Test-Path -LiteralPath $file)) { return $null }
    foreach ($l in (Get-PageLines $file)) {
        if ($l.kind -ne 'text') { continue }
        if ($l.text -match '^\s*[-*]\s*\[[ xX]\]\s*\*\*([HR]-\d+)\*\*') {
            if ($steps.ContainsKey($Matches[1])) { $twice += $Matches[1] }
            $steps[$Matches[1]] = $l.n
        }
    }
    return [pscustomobject] @{ steps = $steps; twice = $twice }
}

# The places the export writes in the kit (the source repository only: a kit's page names them there).
$kitPlaces = @{}
if ($Kind -eq 'paths' -and -not $Paths) {
    foreach ($place in @(Get-KitPlaces $repoRoot) + @('me/README.md')) { $kitPlaces[$place.ToLowerInvariant()] = $true }
}

$read = 0
foreach ($rel in $files) {
    $full = Join-Path $repoRoot $rel
    $read++
    if ($Kind -eq 'counts') {
        foreach ($l in (Get-PageLines $full)) {
            if ($l.kind -notin @('text', 'kituse')) { continue }
            foreach ($m in [regex]::Matches($l.text, $count)) { Hit $rel $l.n ('a count: "' + $m.Value + '"') $l.text }
        }
    }
    elseif ($Kind -eq 'paths') {
        foreach ($p in (Get-PagePathMisses $repoRoot $full)) {
            if ($kitPlaces.ContainsKey(($p.path -replace '\\', '/').ToLowerInvariant())) { continue }
            Hit $rel $p.n ('a path not there: ' + $p.path) $p.text
        }
    }
    else {
        if ((Split-Path -Leaf $full) -cne 'CONTRACT.md') { continue }
        $vrel = Join-Path (Split-Path -Parent $rel) 'VALIDATION.md'
        $vfull = Join-Path $repoRoot $vrel
        if (-not (Test-Path -LiteralPath $vfull)) { Hit $rel 1 'no VALIDATION.md beside it' ''; continue }
        $clauses = [ordered]@{}
        foreach ($l in (Get-PageLines $full)) {
            if ($l.kind -ne 'text') { continue }
            foreach ($m in [regex]::Matches($l.text, '\*\*(C-\d+\.\d+)\*\*')) { $clauses[$m.Groups[1].Value] = $l.n }
        }
        $own = Get-Steps $vfull
        foreach ($s in $own.twice) { Hit $vrel 1 ('a step defined twice: ' + $s) '' }
        $rows = @{}
        $vdir = Split-Path -Parent $vfull
        foreach ($l in (Get-PageLines $vfull)) {
            if ($l.kind -ne 'text') { continue }
            if ($l.text -match '^\s*[-*]\s*\[[xX]\]') { Hit $vrel $l.n 'a ticked step (the run log is the only status)' $l.text }
            if ($l.text -match '^\|\s*(C-\d+\.\d+)\b') {
                $id = $Matches[1]
                if ($rows.ContainsKey($id)) { Hit $vrel $l.n ('a second row for ' + $id) $l.text }
                $rows[$id] = $l.n
                if (-not $clauses.Contains($id)) { Hit $vrel $l.n ('a row for ' + $id + ', not a clause of the contract') $l.text }
            }
            foreach ($m in [regex]::Matches($l.text, '\b([HR]-\d+)\b')) {
                # The cell before the step: a backticked VALIDATION.md there names the page it belongs to.
                $before = $l.text.Substring(0, $m.Index)
                $cut = [Math]::Max($before.LastIndexOf('|'), $before.LastIndexOf(';'))
                if ($cut -ge 0) { $before = $before.Substring($cut + 1) }
                $where = $own; $wrel = $vrel
                $ref = [regex]::Match($before, '`([^`]*VALIDATION\.md)`')
                if ($ref.Success) {
                    $wrel = $ref.Groups[1].Value
                    $cands = @((Join-Path $vdir $wrel), (Join-Path $repoRoot $wrel))
                    $found = @($cands | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1)
                    $where = if ($found.Count) { Get-Steps $found[0] } else { $null }
                }
                if (-not $where) { Hit $vrel $l.n ('a step cited in a page not found: ' + $wrel) $l.text; continue }
                if (-not $where.steps.ContainsKey($m.Groups[1].Value)) { Hit $vrel $l.n ('a step cited that is not there: ' + $m.Groups[1].Value + ' of ' + ($wrel -replace '\\', '/')) $l.text }
            }
        }
        foreach ($id in $clauses.Keys) {
            if (-not $rows.ContainsKey($id)) { Hit $rel $clauses[$id] ('a clause with no row in VALIDATION.md: ' + $id) '' }
        }
    }
}

if ($hits.Count) {
    Write-Host ('pages: {0}: {1} finding(s) in {2} files read:' -f $Kind, $hits.Count, $read)
    $hits | ForEach-Object { Write-Host $_ }
    exit 1
}
Write-Host ('pages: {0}: {1} files read, nothing found' -f $Kind, $read)
exit 0
