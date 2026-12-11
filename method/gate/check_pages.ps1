<#
.SYNOPSIS
    A page stays true: over every tracked markdown file of the repository but those under local/ and target/, one of
    three checks, -Kind counts, paths or coverage.

.DESCRIPTION
    counts    no literal count of what a script prints or a page lists: a number in digits before `cases`,
              `checks`, `steps`, `tests`, `calls`, `kinds`, `layers` or `files`, or in words from three to twenty
              before one of the same but `files` ("hooks: ALL GREEN (<n> cases)" with a number, "a walk of eleven steps"). A
              page says ALL GREEN and names the script. Left alone: a count whose things are named right after it
              (an opening parenthesis or a colon), the count of a coverage table's kind (`3 cases`, then a middle
              dot and the kind, as method/contract_spec.md asks), a run log row, the review line, a `// ` thread,
              a fenced code block.
    paths     every backticked path of a page is there (method/gate/pages_lib.ps1, Get-PagePathMisses). Left
              alone: a `<!-- kit: use -->` line (a text quoted for another repository), a thread, a fenced code
              block.
    coverage  for each CONTRACT.md with a VALIDATION.md beside it: every clause id (`**C-n.m**`) has its row in
              the validation's tables (a row starting on the id), no row names a clause the contract lacks, no
              id has two rows; every by-hand step cited (`H-n`, outside a run log row) is a step of that page, or
              of the page a backticked `.../VALIDATION.md` before it in the same cell names; no step is defined
              twice; no step is ticked (`- [x]`): the run log is the only status.
              A part cut in pages (method/contract_spec.md, the contract's rule 15): each page, a CONTRACT.md in a
              folder of the part's specifications/, is held as a part's contract is, against the VALIDATION.md beside
              it, and has a README.md beside it too. A page opens on its sections 1 to 3 (Role, Does and does not,
              Depends on), left alone; its ten is read off its first section or clause numbered 10 or over (1 for
              10 to 19): a section or a clause of another ten or under 10, a step of its validation outside the
              matching hundred (100 to 199 for the ten 10 to 19), two pages of one part sharing a ten and a step of
              the root's validation numbered 100 or over are each found. In such a part a step cited by any of its
              validations is looked for where its number says: under 100 in the root's validation, in a hundred in
              the validation of the page whose ten matches; not there, or in the hundred of no page, it is found.
              A part with no specifications/ folder is checked as before.
    One line per finding: the file, the line, the kind, what was found. Ends on `pages: <kind>: <n> files read,
    nothing found`, or the findings and exit 1.

.PARAMETER Kind
    counts, paths or coverage.

.PARAMETER Root
    The repository to read. Default: the one this script sits in (two levels up).

.PARAMETER Paths
    The files to read, relative to Root, in place of the tracked files (the cases use it).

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

$files = if ($Paths) { $Paths } else { Get-PageFiles $repoRoot }
if (-not $files) { Write-Host ('pages: {0}: no file to read' -f $Kind); exit 1 }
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

# A page of a part cut in pages: a CONTRACT.md in a folder of `specifications/`.
function Test-PageContract([string] $file) {
    return ((Split-Path -Leaf (Split-Path -Parent (Split-Path -Parent $file))) -eq 'specifications')
}

# A page's ten (1 for the sections 10 to 19) read off its first section or clause numbered 10 or over, and what
# leaves it: a section or a clause of another ten, or under 10. The sections 1, 2 and 3 (Role, Does and does not,
# Depends on) open a page as any contract and are left alone. Each section number named once.
function Get-PageTen([string] $file) {
    $marks = @()
    foreach ($l in (Get-PageLines $file)) {
        if ($l.kind -ne 'text') { continue }
        if ($l.text -match '^##\s+(\d+)\.') { $marks += [pscustomobject] @{ num = [int] $Matches[1]; id = ('section ' + $Matches[1]); n = $l.n; text = $l.text; opening = ([int] $Matches[1] -ge 1 -and [int] $Matches[1] -le 3) } }
        foreach ($m in [regex]::Matches($l.text, '\*\*(C-(\d+)\.\d+)\*\*')) { $marks += [pscustomobject] @{ num = [int] $m.Groups[2].Value; id = $m.Groups[1].Value; n = $l.n; text = $l.text; opening = $false } }
    }
    $off = @()
    $ten = $null
    foreach ($k in $marks) { if ($k.num -ge 10) { $ten = [int] [Math]::Floor($k.num / 10); break } }
    $named = @{}
    foreach ($k in $marks) {
        if ($k.opening) { continue }
        if (($null -ne $ten -and [Math]::Floor($k.num / 10) -eq $ten) -or $named.ContainsKey($k.num)) { continue }
        $named[$k.num] = $true
        if ($null -eq $ten) {
            $off += [pscustomobject] @{ n = $k.n; what = ('a page''s sections under 10 (a page opens on 1 to 3, then takes one ten, 10 to 19 the first): ' + $k.id); text = $k.text }
        }
        else {
            $off += [pscustomobject] @{ n = $k.n; what = ('a section outside its page''s ten (' + ($ten * 10) + ' to ' + ($ten * 10 + 9) + '): ' + $k.id); text = $k.text }
        }
    }
    return [pscustomobject] @{ ten = $ten; off = $off }
}

# A path relative to the repository, with forward slashes: a folder and a file in it.
function Join-Rel([string] $dir, [string] $leaf) {
    if ($dir) { return (($dir -replace '\\', '/').TrimEnd('/') + '/' + $leaf) }
    return $leaf
}

# The pages of a part cut in pages: each folder of its `specifications/` holding a CONTRACT.md, with its ten.
function Get-PartPages([string] $dir) {
    $spec = Join-Path $dir 'specifications'
    if (-not (Test-Path -LiteralPath $spec -PathType Container)) { return @() }
    $out = @()
    foreach ($d in @(Get-ChildItem -LiteralPath $spec -Directory | Sort-Object Name)) {
        $c = Join-Path $d.FullName 'CONTRACT.md'
        if (-not (Test-Path -LiteralPath $c -PathType Leaf)) { continue }
        $out += [pscustomobject] @{ rel = ('specifications/' + $d.Name + '/CONTRACT.md'); ten = (Get-PageTen $c).ten }
    }
    return $out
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
            Hit $rel $p.n ('a path not there: ' + $p.path) $p.text
        }
    }
    else {
        if ((Split-Path -Leaf $full) -cne 'CONTRACT.md') { continue }
        $vrel = 'VALIDATION.md'
        if (Split-Path -Parent $rel) { $vrel = Join-Path (Split-Path -Parent $rel) 'VALIDATION.md' }
        $vfull = Join-Path $repoRoot $vrel
        # A page of a part cut in pages: its README beside it, its sections inside its ten.
        $ten = $null
        $isPage = Test-PageContract $full
        if ($isPage) {
            if (-not (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $full) 'README.md'))) { Hit $rel 1 'a page with no README.md beside it' '' }
            $pt = Get-PageTen $full
            $ten = $pt.ten
            foreach ($o in $pt.off) { Hit $rel $o.n $o.what $o.text }
        }
        if (-not (Test-Path -LiteralPath $vfull)) { Hit $rel 1 'no VALIDATION.md beside it' ''; continue }
        $clauses = [ordered]@{}
        foreach ($l in (Get-PageLines $full)) {
            if ($l.kind -ne 'text') { continue }
            foreach ($m in [regex]::Matches($l.text, '\*\*(C-\d+\.\d+)\*\*')) { $clauses[$m.Groups[1].Value] = $l.n }
        }
        $own = Get-Steps $vfull
        foreach ($s in $own.twice) { Hit $vrel 1 ('a step defined twice: ' + $s) '' }
        # A page's steps take the hundred of its ten; the steps of a part cut in pages, at its root, stay under 100.
        $pages = @()
        if (-not $isPage) { $pages = @(Get-PartPages (Split-Path -Parent $full)) }
        # The part this validation belongs to, when it is cut in pages: its folder, relative and full, and its pages.
        $partRel = Split-Path -Parent $rel
        if ($isPage) { $partRel = Split-Path -Parent (Split-Path -Parent $partRel) }
        $partFull = $repoRoot
        if ($partRel) { $partFull = Join-Path $repoRoot $partRel }
        $partPages = $pages
        if ($isPage) { $partPages = @(Get-PartPages $partFull) }
        $cutPart = ($partPages.Count -gt 0)
        $stepsOf = @{}
        foreach ($s in @($own.steps.Keys | Sort-Object)) {
            $num = [int] ($s -replace '^[HR]-', '')
            if ($isPage -and $null -ne $ten -and [Math]::Floor($num / 100) -ne $ten) {
                Hit $vrel $own.steps[$s] ('a step outside its page''s hundred (' + ($ten * 100) + ' to ' + ($ten * 100 + 99) + '): ' + $s) ''
            }
            if ($pages.Count -and $num -ge 100) { Hit $vrel $own.steps[$s] ('a step of the part as a whole numbered 100 or over: ' + $s) '' }
        }
        # Two pages of one part sharing a ten.
        $byTen = @{}
        foreach ($p in $pages) {
            if ($null -eq $p.ten) { continue }
            if (-not $byTen.ContainsKey($p.ten)) { $byTen[$p.ten] = @() }
            $byTen[$p.ten] += $p.rel
        }
        foreach ($t in @($byTen.Keys | Sort-Object)) {
            if ($byTen[$t].Count -gt 1) { Hit $rel 1 ('two pages sharing the ten ' + ($t * 10) + ' to ' + ($t * 10 + 9) + ': ' + ($byTen[$t] -join ', ')) '' }
        }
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
            # A step's own title line defines it and cites nothing, in a part cut in pages.
            if ($cutPart -and $l.text -match '^\s*[-*]\s*\[[ xX]\]\s*\*\*[HR]-\d+\*\*') { continue }
            foreach ($m in [regex]::Matches($l.text, '\b([HR]-\d+)\b')) {
                if ($cutPart) {
                    # A part cut in pages: a step's number says where it lives, under 100 in the frame's walk, in a
                    # hundred in the walk of the page whose ten matches.
                    $sid = $m.Groups[1].Value
                    $hundred = [int] [Math]::Floor(([int] ($sid -replace '^[HR]-', '')) / 100)
                    $wrel = $null
                    if ($hundred -eq 0) { $wrel = Join-Rel $partRel 'VALIDATION.md' }
                    else {
                        $pg = @($partPages | Where-Object { $_.ten -eq $hundred } | Select-Object -First 1)
                        if ($pg.Count) { $wrel = Join-Rel $partRel ($pg[0].rel -replace 'CONTRACT\.md$', 'VALIDATION.md') }
                    }
                    if (-not $wrel) { Hit $vrel $l.n ('a step cited in the hundred of no subject: ' + $sid + ' (no page of the part takes ' + ($hundred * 100) + ' to ' + ($hundred * 100 + 99) + ')') $l.text; continue }
                    if (-not $stepsOf.ContainsKey($wrel)) { $stepsOf[$wrel] = Get-Steps (Join-Path $repoRoot $wrel) }
                    if (-not $stepsOf[$wrel]) { Hit $vrel $l.n ('a step cited in a page not found: ' + $wrel) $l.text; continue }
                    if (-not $stepsOf[$wrel].steps.ContainsKey($sid)) { Hit $vrel $l.n ('a step cited that is not there: ' + $sid + ' of ' + $wrel) $l.text }
                    continue
                }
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
