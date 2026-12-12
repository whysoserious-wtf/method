<#
.SYNOPSIS
    The cases of check_history.ps1 over made-up pages under target/history-test/, then the check itself
    over every tracked page of the repository.

.DESCRIPTION
    Each case writes one page, runs check_history.ps1 -Paths on it, and looks at the exit code and the
    kind named: a pass number, a revision, a date and a quotation are each found; a review line keeps its
    two dates and the mark, and its history (an update, a pass, a third date) is found; the owner's
    threads are counted, never red; a run log row and a fenced code block are left alone. Ends on `history: ALL GREEN (<n> cases)`, then runs
    the check over the repository (`history: <n> files read, no history word`); exit 1 on a failed case
    or a red check.

.PARAMETER Root
    The repository to read. Default: the one this script sits in (two levels up).

.NOTES
    Windows PowerShell 5.1. Writes under target/history-test/ only.
#>
[CmdletBinding()]
param([string] $Root)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
$check = Join-Path $PSScriptRoot 'check_history.ps1'
$base = Join-Path $repoRoot 'target\history-test'
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
New-Item -ItemType Directory -Force -Path $base | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Run([string] $name, [string] $text) {
    [IO.File]::WriteAllText((Join-Path $base $name), $text, $utf8)
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $check -Root $base -Paths $name 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; text = (@($out | ForEach-Object { "$_" }) -join "`n") }
}
$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok) {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: ' + $name) }
}
$head = "# a page`n`n> written by someone 2026-01-01 - reviewed by the owner: not yet`n`n"

$r = Run 'pass.md' ($head + "The tree, since pass 13, holds every file.`n")
Case 'a pass number is found' ($r.code -eq 1 -and $r.text -match 'pass\.md:5: pass: ')
$r = Run 'revision.md' ($head + "- **C-1.1** *(amended in r4)* The mark is written.`n")
Case 'a revision is found' ($r.code -eq 1 -and $r.text -match 'revision\.md:5: revision: ')
$r = Run 'date.md' ($head + "The hook refuses a chained line (since 2026-10-24).`n")
Case 'a date is found' ($r.code -eq 1 -and $r.text -match 'date\.md:5: date: ')
$r = Run 'change.md' ($head + "What it no longer shows: the More chip.`n")
Case 'a change told is found' ($r.code -eq 1 -and $r.text -match 'change\.md:5: change: ')
$r = Run 'decided.md' ($head + "**Decided**: the name. **Still open**: the walk.`n")
Case 'a Decided and Still open heading is found' ($r.code -eq 1 -and $r.text -match 'decided\.md:5: change: ')
$r = Run 'longer.md' ($head + "A pass that takes longer than an hour is named; once the owner says yes, it runs.`n")
Case 'longer and once alone are left alone' ($r.code -eq 0)
$r = Run 'words.md' ($head + "We want the side bar plain, in his words, `"useless`".`n")
Case 'a quotation is found' ($r.code -eq 1 -and $r.text -match 'words\.md:5: words: ')
$r = Run 'review.md' ("# a page`n`n> written by the agent 2026-11-04 for another user - reviewed by the owner: 2026-11-09, ok`n`nThe page as it stands.`n")
Case 'the review line keeps its two dates and the mark' ($r.code -eq 0 -and $r.text -match 'history: 1 files read, no history word; 0 owner thread')
$r = Run 'reviewhist.md' ("# a page`n`n> written by the agent 2026-11-04 - updated by a builder 2026-11-06 for the agent, pass 3 - reviewed by the owner: not yet`n`nThe page as it stands.`n")
Case 'the review line holding an update, a pass, a third date is found' ($r.code -eq 1 -and $r.text -match 'reviewhist\.md:3: review: ')
$r = Run 'thread.md' ($head + "The page as it stands.`n// why this word?`n// agent: because it names the thing.`n`nMore text.`n// and this one?`n")
Case 'two owner threads are counted, never red' ($r.code -eq 0 -and $r.text -match '2 owner thread\(s\) open' -and $r.text -match 'thread: thread\.md:6: ')
$r = Run 'runlog.md' ($head + "## 5. Run log`n`n| Date | Who |`n|---|---|`n| 2026-11-09 | the owner, pass 22 walked, his words: `"ok`" |`n")
Case 'a run log row is left alone' ($r.code -eq 0)
$r = Run 'fence.md' ($head + "The example:`n`n``````text`nsince pass 4, on 2026-11-05`n```````n`nAfter it, the page as it stands.`n")
Case 'a fenced code block is left alone' ($r.code -eq 0)
# last: the road file written here gives the agent a name for the case below only
[IO.File]::WriteAllText((Join-Path $base 'road.yaml'), "agent: Ada`n", $utf8)
$r = Run 'named.md' ($head + "// ada: an answer of the agent's under its name, alone.`n`nMore text.`n// a note`n// Ada: its answer`n")
Case 'an answer under the road file''s name opens no thread' ($r.code -eq 0 -and $r.text -match '1 owner thread\(s\) open' -and $r.text -match 'thread: named\.md:8: ')

if ($script:failed.Count) {
    Write-Output ('history: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('history: ALL GREEN ({0} cases)' -f $script:cases)

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $check -Root $repoRoot
exit $LASTEXITCODE
