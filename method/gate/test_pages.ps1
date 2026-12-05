<#
.SYNOPSIS
    The cases of check_pages.ps1 for one kind (counts, paths or coverage) over made-up pages under
    target/pages-test/<kind>/, then the check itself over every tracked page of the repository.

.DESCRIPTION
    Each case writes its pages, runs check_pages.ps1 -Kind <kind> -Paths on them, and reads the exit code and the
    finding named.
      counts    a count of cases in a quoted line and a count of steps in words are found; a coverage kind's count,
                a count named right after it, a run log row and a fenced block are left alone
      paths     a path that is there is green, one that is not is found, from the page's folder too; a placeholder, a
                pattern, target/, a folder of a machine and a `kit: use` line are left alone
      coverage  a contract and its validation that agree are green; a clause with no row, a row with no clause, a
                clause with two rows, a step cited that is not there and a ticked step are each found; a step of
                another page, cited through its backticked VALIDATION.md, is found there; a run log row is left alone
    Ends on `pages <kind>: ALL GREEN (<n> cases)`, then runs the check over the repository; exit 1 on a failed case
    or a red check.

.PARAMETER Kind
    counts, paths or coverage.

.PARAMETER Root
    The repository to read. Default: the one this script sits in (two levels up).

.NOTES
    Windows PowerShell 5.1. Writes under target/pages-test/ only. The source stays ASCII.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateSet('counts', 'paths', 'coverage')][string] $Kind,
    [string] $Root
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
$check = Join-Path $PSScriptRoot 'check_pages.ps1'
$base = Join-Path $repoRoot ('target\pages-test\' + $Kind)
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
New-Item -ItemType Directory -Force -Path $base | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding($false)
$dot = [string] [char] 0x00B7

function Put([string] $name, [string] $text) {
    $full = Join-Path $base $name
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $full) | Out-Null
    [IO.File]::WriteAllText($full, $text, $utf8)
}
function Run([string[]] $paths) {
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $check -Kind $Kind -Root $base -Paths $paths 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; text = (@($out | ForEach-Object { "$_" }) -join "`n") }
}
$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok, $r) {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: ' + $name); if ($r) { Write-Output ('    ' + $r.text) } }
}
$head = "# a page`n`n> written by someone 2026-01-01 - reviewed by the owner: not yet`n`n"
Put 'status.yaml' "parts:`n"

if ($Kind -eq 'counts') {
    Put 'cases.md' ($head + "- See: one line ``hooks: ALL GREEN (12 cases)``.`n")
    $r = Run 'cases.md'; Case 'a count of cases in a quoted line is found' ($r.code -eq 1 -and $r.text -match 'cases\.md:5: a count: "12 cases"') $r
    Put 'steps.md' ($head + "- By hand: a walk of eleven steps, each Do, See, Proves.`n")
    $r = Run 'steps.md'; Case 'a count of steps in words is found' ($r.code -eq 1 -and $r.text -match 'steps\.md:5: a count: "eleven steps"') $r
    Put 'kind.md' ($head + "| C-4.1 | 3 cases $dot input (a bad file, an empty one, a missing key) | H-1 |`n")
    $r = Run 'kind.md'; Case 'a coverage kind''s count is left alone' ($r.code -eq 0) $r
    Put 'named.md' ($head + "A card shows its six steps (CONTRACT, README, VALIDATION, desk, bench, locked); four kinds: refused, asks, let through, input.`n")
    $r = Run 'named.md'; Case 'a count named right after it is left alone' ($r.code -eq 0) $r
    Put 'left.md' ($head + "## Run log`n`n| Date | Who |`n|---|---|`n| 2026-11-09 | green, 44 checks |`n`n``````text`nhooks: ALL GREEN (30 cases)`n```````n")
    $r = Run 'left.md'; Case 'a run log row and a fenced block are left alone' ($r.code -eq 0) $r
}
elseif ($Kind -eq 'paths') {
    Put 'docs/a.md' $head
    Put 'there.md' ($head + "Read ``docs/a.md`` first.`n")
    $r = Run 'there.md'; Case 'a path that is there is green' ($r.code -eq 0) $r
    Put 'missing.md' ($head + "Read ``docs/b.md`` first.`n")
    $r = Run 'missing.md'; Case 'a path that is not there is found' ($r.code -eq 1 -and $r.text -match 'missing\.md:5: a path not there: docs/b\.md') $r
    Put 'docs/sub/up.md' ($head + "Its sibling: ``../a.md``; a missing one: ``../c.md``.`n")
    $r = Run 'docs/sub/up.md'; Case 'a path read from the page''s folder' ($r.code -eq 1 -and $r.text -match 'a path not there: \.\./c\.md' -and $r.text -notmatch 'not there: \.\./a\.md') $r
    Put 'left.md' ($head + "Not paths: ``<your clone>/x.md``, ``docs/*.md``, ``target/x.md``, ``C:/x/y.md``.`n<!-- kit: use Read ``docs/z.md``. -->`n")
    $r = Run 'left.md'; Case 'a placeholder, a pattern, target/, a machine''s folder and a kit: use line are left alone' ($r.code -eq 0) $r
}
else {
    $contract = $head + "## 4. A theme`n`n- **C-4.1** One promise.`n- **C-4.2** Another.`n"
    $steps = "## 4. By hand`n`n- [ ] **H-1** A step.`n  - Proves: C-4.1.`n- [ ] **H-2** Another.`n  - Proves: C-4.2.`n`n## 5. Run log`n`n| Date | Who | Steps |`n|---|---|---|`n| 2026-11-09 | the owner | H-1 to H-9 |`n"
    function Pair([string] $dir, [string] $rows, [string] $more = '') {
        Put ($dir + '/CONTRACT.md') $contract
        Put ($dir + '/VALIDATION.md') ($head + "| Clause | Automated | By hand |`n|---|---|---|`n" + $rows + "`n" + $more + $steps)
    }
    Pair 'good' "| C-4.1 | 1 case $dot input | H-1 |`n| C-4.2 | - | H-2 |"
    $r = Run 'good/CONTRACT.md'; Case 'a contract and its validation that agree are green, a run log row left alone' ($r.code -eq 0) $r
    Pair 'norow' "| C-4.1 | - | H-1 |"
    $r = Run 'norow/CONTRACT.md'; Case 'a clause with no row is found' ($r.code -eq 1 -and $r.text -match 'a clause with no row in VALIDATION\.md: C-4\.2') $r
    Pair 'noclause' "| C-4.1 | - | H-1 |`n| C-4.2 | - | H-2 |`n| C-4.3 | - | H-2 |"
    $r = Run 'noclause/CONTRACT.md'; Case 'a row with no clause is found' ($r.code -eq 1 -and $r.text -match 'a row for C-4\.3, not a clause') $r
    Pair 'twice' "| C-4.1 | - | H-1 |`n| C-4.2 | - | H-2 |`n| C-4.2 | - | H-1 |"
    $r = Run 'twice/CONTRACT.md'; Case 'a clause with two rows is found' ($r.code -eq 1 -and $r.text -match 'a second row for C-4\.2') $r
    Pair 'nostep' "| C-4.1 | - | H-1 |`n| C-4.2 | - | H-3 |"
    $r = Run 'nostep/CONTRACT.md'; Case 'a step cited that is not there is found' ($r.code -eq 1 -and $r.text -match 'a step cited that is not there: H-3') $r
    Pair 'tick' "| C-4.1 | - | H-1 |`n| C-4.2 | - | H-2 |"
    Put 'tick/VALIDATION.md' ([IO.File]::ReadAllText((Join-Path $base 'tick/VALIDATION.md')).Replace('- [ ] **H-2**', '- [x] **H-2**'))
    $r = Run 'tick/CONTRACT.md'; Case 'a ticked step is found' ($r.code -eq 1 -and $r.text -match 'a ticked step') $r
    Pair 'other' "| C-4.1 | - | H-1; ``../good/VALIDATION.md`` H-2 |`n| C-4.2 | - | ``../good/VALIDATION.md`` H-7 |"
    $r = Run 'other/CONTRACT.md'; Case 'a step of another page is found there' ($r.code -eq 1 -and $r.text -match 'a step cited that is not there: H-7 of \.\./good/VALIDATION\.md' -and $r.text -notmatch 'H-2 of') $r
}

if ($script:failed.Count) {
    Write-Output ('pages {0}: {1} of {2} cases failed' -f $Kind, $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('pages {0}: ALL GREEN ({1} cases)' -f $Kind, $script:cases)

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $check -Kind $Kind -Root $repoRoot
exit $LASTEXITCODE
