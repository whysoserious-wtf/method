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
                another page, cited through its backticked VALIDATION.md, is found there; a run log row is left alone;
                a part cut in pages, each page against its own validation, is green; a page's clause with no row, a
                page's sections leaving its ten, two pages sharing a ten, a page's step outside its hundred, a root
                step of 100 or over, a page with no README or no validation beside it are each found; a page opening
                on 1 to 3, a frame citing its pages' steps and a page citing the frame's and another page's are
                green; a step cited in the hundred of no page, a step not where its number says and a page's
                section 4 are each found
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

    # A part cut in pages: the frame at its root (no clause of its own), each page under specifications/ its own three
    # pages. Each case its own folder, the check run over every page of it.
    function Cut([string] $dir) {
        Put ($dir + '/CONTRACT.md') ($head + "## 1. Role`n`nThe frame.`n`n## 2. Pages`n`n- reading: what it reads.`n- writing: what it writes.`n")
        Put ($dir + '/VALIDATION.md') ($head + "- [ ] **H-001** The part as a whole.`n`n| Page | Its validation |`n|---|---|`n| reading | ``specifications/reading/VALIDATION.md`` |`n")
        foreach ($pg in @(@('reading', 1), @('writing', 2))) {
            $p = $dir + '/specifications/' + $pg[0]
            Put ($p + '/README.md') $head
            Put ($p + '/CONTRACT.md') ($head + ("## {0}0. Role`n`nOne subject.`n`n## {0}1. A theme`n`n- **C-{0}1.1** One promise.`n- **C-{0}1.2** Another.`n" -f $pg[1]))
            Put ($p + '/VALIDATION.md') ($head + ("| Clause | Automated | By hand |`n|---|---|---|`n| C-{0}1.1 | - | H-{0}01 |`n| C-{0}1.2 | - | H-{0}01 |`n`n- [ ] **H-{0}01** A step.`n" -f $pg[1]))
        }
    }
    function RunIn([string] $dir) {
        $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $check -Kind $Kind -Root (Join-Path $base $dir) 2>&1
        return [pscustomobject] @{ code = $LASTEXITCODE; text = (@($out | ForEach-Object { "$_" }) -join "`n") }
    }
    Cut 'cut-good'
    $r = RunIn 'cut-good'; Case 'a part cut in pages, each page held against its own validation: green' ($r.code -eq 0 -and $r.text -match 'nothing found') $r
    Cut 'cut-norow'
    Put 'cut-norow/specifications/writing/VALIDATION.md' ($head + "| Clause | Automated | By hand |`n|---|---|---|`n| C-21.2 | - | H-201 |`n`n- [ ] **H-201** A step.`n")
    $r = RunIn 'cut-norow'; Case 'a page''s clause with no row in its own validation is found, named with the page' ($r.code -eq 1 -and $r.text -match 'specifications/writing/CONTRACT\.md:\d+: a clause with no row in VALIDATION\.md: C-21\.1') $r
    Cut 'cut-leaves'
    Put 'cut-leaves/specifications/writing/CONTRACT.md' ($head + "## 20. Role`n`nOne subject.`n`n## 31. A theme`n`n- **C-31.1** One promise.`n")
    $r = RunIn 'cut-leaves'; Case 'a page whose sections leave its ten is found' ($r.code -eq 1 -and $r.text -match 'writing/CONTRACT\.md:\d+: a section outside its page''s ten \(20 to 29\): section 31') $r
    Cut 'cut-shared'
    Put 'cut-shared/specifications/writing/CONTRACT.md' ($head + "## 10. Role`n`nOne subject.`n`n## 11. A theme`n`n- **C-21.1** One promise.`n- **C-21.2** Another.`n")
    $r = RunIn 'cut-shared'; Case 'two pages of one part sharing a ten are found, both named' ($r.code -eq 1 -and $r.text -match '(?m)^\s*CONTRACT\.md:1: two pages sharing the ten 10 to 19: specifications/reading/CONTRACT\.md, specifications/writing/CONTRACT\.md') $r
    Cut 'cut-hundred'
    Put 'cut-hundred/specifications/writing/VALIDATION.md' ($head + "| Clause | Automated | By hand |`n|---|---|---|`n| C-21.1 | - | H-301 |`n| C-21.2 | - | H-301 |`n`n- [ ] **H-301** A step.`n")
    $r = RunIn 'cut-hundred'; Case 'a page''s step outside its hundred is found' ($r.code -eq 1 -and $r.text -match 'writing/VALIDATION\.md:\d+: a step outside its page''s hundred \(200 to 299\): H-301') $r
    Cut 'cut-root'
    Put 'cut-root/VALIDATION.md' ($head + "- [ ] **H-101** The part as a whole.`n")
    $r = RunIn 'cut-root'; Case 'a root step of a part cut in pages numbered 100 or over is found' ($r.code -eq 1 -and $r.text -match 'VALIDATION\.md:\d+: a step of the part as a whole numbered 100 or over: H-101') $r
    Cut 'cut-alone'
    Remove-Item -LiteralPath (Join-Path $base 'cut-alone/specifications/writing/README.md') -Force
    Remove-Item -LiteralPath (Join-Path $base 'cut-alone/specifications/reading/VALIDATION.md') -Force
    $r = RunIn 'cut-alone'; Case 'a page with no README or no validation beside it is found, each named' ($r.code -eq 1 -and $r.text -match 'writing/CONTRACT\.md:1: a page with no README\.md beside it' -and $r.text -match 'reading/CONTRACT\.md:1: no VALIDATION\.md beside it') $r
    Cut 'cut-opening'
    Put 'cut-opening/specifications/reading/CONTRACT.md' ($head + "## 1. Role`n`nOne subject.`n`n## 2. Does and does not`n`nDoes:`n- one thing.`n`n## 3. Depends on`n`nNothing.`n`n## 11. A theme`n`n- **C-11.1** One promise.`n- **C-11.2** Another.`n")
    $r = RunIn 'cut-opening'; Case 'a page opening on its Role, Does and does not and Depends on, numbered 1 to 3: green' ($r.code -eq 0 -and $r.text -match 'nothing found') $r
    Cut 'cut-frame-cites'
    Put 'cut-frame-cites/VALIDATION.md' ($head + "- [ ] **H-001** The part as a whole.`n`n| Page | Its clauses | Its steps | Its validation |`n|---|---|---|---|`n| reading | C-11.1 - C-11.2 | H-101 | specifications/reading/VALIDATION.md |`n| writing | C-21.1 - C-21.2 | H-201 | specifications/writing/VALIDATION.md |`n")
    $r = RunIn 'cut-frame-cites'; Case 'the frame''s table citing its pages'' steps: green' ($r.code -eq 0 -and $r.text -match 'nothing found') $r
    Cut 'cut-cross'
    Put 'cut-cross/specifications/writing/VALIDATION.md' ($head + "| Clause | Automated | By hand |`n|---|---|---|`n| C-21.1 | - | H-001 |`n| C-21.2 | - | H-201, H-101 |`n`n- [ ] **H-201** A step.`n")
    $r = RunIn 'cut-cross'; Case 'a page citing a step of the frame and one of another page: green' ($r.code -eq 0 -and $r.text -match 'nothing found') $r
    Cut 'cut-nosubject'
    Put 'cut-nosubject/specifications/writing/VALIDATION.md' ($head + "| Clause | Automated | By hand |`n|---|---|---|`n| C-21.1 | - | H-201 |`n| C-21.2 | - | H-301 |`n`n- [ ] **H-201** A step.`n")
    $r = RunIn 'cut-nosubject'; Case 'a step cited in the hundred of no page is found' ($r.code -eq 1 -and $r.text -match 'writing/VALIDATION\.md:\d+: a step cited in the hundred of no subject: H-301') $r
    Cut 'cut-elsewhere'
    Put 'cut-elsewhere/VALIDATION.md' ($head + "- [ ] **H-001** The part as a whole.`n`n| Page | Its steps |`n|---|---|`n| reading | H-102 |`n| writing | H-002 |`n")
    $r = RunIn 'cut-elsewhere'; Case 'a step cited that is not where its number says is found, named with the validation looked in' ($r.code -eq 1 -and $r.text -match 'a step cited that is not there: H-102 of specifications/reading/VALIDATION\.md' -and $r.text -match 'a step cited that is not there: H-002 of VALIDATION\.md') $r
    Cut 'cut-four'
    Put 'cut-four/specifications/writing/CONTRACT.md' ($head + "## 1. Role`n`nOne subject.`n`n## 4. A theme`n`nNone.`n`n## 21. A theme`n`n- **C-21.1** One promise.`n- **C-21.2** Another.`n")
    $r = RunIn 'cut-four'; Case 'a page''s section 4 is found' ($r.code -eq 1 -and $r.text -match 'writing/CONTRACT\.md:\d+: a section outside its page''s ten \(20 to 29\): section 4') $r
}

if ($script:failed.Count) {
    Write-Output ('pages {0}: {1} of {2} cases failed' -f $Kind, $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('pages {0}: ALL GREEN ({1} cases)' -f $Kind, $script:cases)

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $check -Kind $Kind -Root $repoRoot
exit $LASTEXITCODE
