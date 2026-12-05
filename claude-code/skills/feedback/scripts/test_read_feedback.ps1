<#
.SYNOPSIS
    The cases of read_feedback.ps1, over a temporary folder of five made-up notes.
.DESCRIPTION
    The notes: one unread with its picture (the app's shape), one read on a date, one sent with a
    long remark, one with no picture and no words (the extension's shape), and a `.2` of the same
    second written with a BOM and CRLF line breaks. Then -Unread, -Summary and -Mark: the review
    field rewritten and nothing else, a bad stamp, an unknown one and a bad date refused with
    nothing written. Then -Archive over three notes stamped from today's date: a read one of last
    month moves with its picture, an unread one and one of this month stay. The folder is removed
    at the end. Prints `read_feedback: ALL GREEN (n checks)`,
    exit 0; else every failed case and exit 1. Called by method/gate/verify.ps1.
.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/skills/feedback/scripts/test_read_feedback.ps1
#>
[CmdletBinding()]
param()

$reader = Join-Path $PSScriptRoot 'read_feedback.ps1'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('read_feedback_' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$dir = Join-Path $tmp 'feedback'
$empty = Join-Path $tmp 'no-feedback-here'
$plain = New-Object System.Text.UTF8Encoding($false)
$withBom = New-Object System.Text.UTF8Encoding($true)
$dot = [string] [char] 0xB7
$script:checks = 0
$script:failed = New-Object System.Collections.ArrayList

function Test-Case([string] $name, [bool] $ok) {
    $script:checks++
    if (-not $ok) { [void] $script:failed.Add($name) }
}

# The reader's printed lines, as an array of strings even when it printed one.
function Invoke-Reader {
    , @(& $reader @args | ForEach-Object { "$_" })
}

# A note's text in the standard's shape; the lines joined by `$eol`.
function New-Note([string] $time, [string] $screen, [string] $from, [string] $field, [string[]] $words, [string[]] $state, [string] $eol) {
    $date = '2026-11-05'
    $lines = @("# Feedback $date $time $dot $screen", '', "> written by the owner $date from $from $dot reviewed by the agent: $field", '') +
        $words + @('', '## State', '') + $state + @('', '## Last events', '', "- 20:15:01 capture $dot inbox/M-0110.md", '')
    $lines -join $eol
}

$long = 'The second page is ugly and the table runs off the right edge when the window is narrow'
$notes = [ordered]@{
    '20261105-201503'   = @{ text = (New-Note '20:15:03' 'Plan' 'the app' 'not yet' @('The button is cut', 'reviewed by the agent: not yet, said in his words') @('- route: plan', '- screenshot: 20261105-201503.png', '- open turn: none') "`n"); png = $true; bom = $false }
    '20261105-201503.2' = @{ text = (New-Note '20:15:03' 'the project page' 'the extension' 'not yet' @('\# a heading in his words') @('- repository: C:\x', '- open: the project page') "`r`n"); png = $true; bom = $true }
    '20261105-201610'   = @{ text = (New-Note '20:16:10' 'Plan' 'the app' '2026-11-05' @('Read already') @('- route: plan') "`n"); png = $true; bom = $false }
    '20261105-201720'   = @{ text = (New-Note '20:17:20' 'Mail' 'the app' 'not yet' @($long) @('- route: mail', '- open turn: none', '- sent: 20:18:00') "`n"); png = $true; bom = $false }
    '20261105-201830'   = @{ text = (New-Note '20:18:30' 'docs/x.md' 'the extension' 'not yet' @('(no words: the picture only)') @('- screenshot: none (the window has no size)') "`n"); png = $false; bom = $false }
}

try {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    New-Item -ItemType Directory -Path $empty -Force | Out-Null
    foreach ($stamp in $notes.Keys) {
        $n = $notes[$stamp]
        $enc = if ($n.bom) { $withBom } else { $plain }
        [IO.File]::WriteAllText((Join-Path $dir "$stamp.md"), $n.text, $enc)
        if ($n.png) { [IO.File]::WriteAllBytes((Join-Path $dir "$stamp.png"), [byte[]] (137, 80, 78, 71)) }
    }
    [IO.File]::WriteAllText((Join-Path $dir 'notes.md'), "# not a note`n", $plain)
    $before = @(Get-ChildItem -LiteralPath $dir -File).Count

    # The list: five rows and the summary, oldest first, the stray file left out.
    $all = Invoke-Reader -Root $tmp
    Test-Case 'exit 0 on the list' ($LASTEXITCODE -eq 0)
    Test-Case 'five rows and the summary' ($all.Count -eq 6)
    Test-Case 'the summary counts' ($all[-1] -eq 'feedback: 5 notes, 4 unread, 1 sent')
    Test-Case 'oldest first, the .2 after its second' ($all[0].StartsWith('20261105-201503 ') -and $all[1].StartsWith('20261105-201503.2 '))
    $row = @($all | Where-Object { $_.StartsWith('20261105-201503 ') })[0]
    Test-Case 'unread, unsent, picture' ($row -match ' unread +unsent +picture ')
    Test-Case 'the screen and the first line of his words' ($row.EndsWith('Plan: The button is cut'))
    $row = @($all | Where-Object { $_.StartsWith('20261105-201610 ') })[0]
    Test-Case 'a read note shows its date' ($row -match ' read 2026-11-05 ')
    $row = @($all | Where-Object { $_.StartsWith('20261105-201720 ') })[0]
    Test-Case 'a sent note says sent' ($row -match ' sent +picture ')
    $words = $row.Substring($row.IndexOf('Mail: ') + 6)
    Test-Case 'his words cut at sixty characters' ($words.Length -eq 60 -and $words.EndsWith([string] [char] 0x2026) -and $long.StartsWith($words.Substring(0, 59)))
    $row = @($all | Where-Object { $_.StartsWith('20261105-201830 ') })[0]
    Test-Case 'a missing picture said' ($row -match ' no picture ')
    Test-Case 'the picture alone said' ($row.EndsWith('docs/x.md: (no words: the picture only)'))
    $row = @($all | Where-Object { $_.StartsWith('20261105-201503.2 ') })[0]
    Test-Case 'the .2 read through its BOM and CRLF, the # unescaped' ($row.EndsWith('the project page: # a heading in his words'))
    Test-Case 'the stray file left out' (-not @($all | Where-Object { $_ -match 'not a note|^notes' }).Count)

    # -Unread and -Summary.
    $unread = Invoke-Reader -Root $tmp -Unread
    Test-Case 'four unread rows and the summary' ($unread.Count -eq 5 -and -not @($unread | Where-Object { $_.StartsWith('20261105-201610') }).Count)
    $sum = Invoke-Reader -Root $tmp -Summary
    Test-Case 'the summary alone' ($sum.Count -eq 1 -and $sum[0] -eq 'feedback: 5 notes, 4 unread, 1 sent')

    # -Mark: the review field only, his words and the file's bytes kept.
    $path = Join-Path $dir '20261105-201503.md'
    $want = $notes['20261105-201503'].text.Replace('the app ' + $dot + ' reviewed by the agent: not yet', 'the app ' + $dot + ' reviewed by the agent: 2026-11-06')
    $out = Invoke-Reader -Root $tmp -Mark 20261105-201503 2026-11-06
    Test-Case 'exit 0 on a mark' ($LASTEXITCODE -eq 0)
    Test-Case 'the mark said' ($out[0] -eq 'read_feedback: 20261105-201503 marked read by the agent 2026-11-06 (was not yet)')
    $got = [IO.File]::ReadAllText($path, $plain)
    Test-Case 'only the review field rewritten' ($got -ceq $want)
    Test-Case 'his words that look like the field kept' ($got.Contains("`nreviewed by the agent: not yet, said in his words`n"))
    $sum = Invoke-Reader -Root $tmp -Summary
    Test-Case 'one fewer unread' ($sum[0] -eq 'feedback: 5 notes, 3 unread, 1 sent')

    $path = Join-Path $dir '20261105-201503.2.md'
    $want = $notes['20261105-201503.2'].text.Replace('reviewed by the agent: not yet', 'reviewed by the agent: 2026-11-06')
    $out = Invoke-Reader -Root $tmp -Mark 20261105-201503.2 2026-11-06
    $bytes = [IO.File]::ReadAllBytes($path)
    Test-Case 'the .2 marked, its BOM kept' ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    Test-Case 'the .2 marked, its CRLF kept' ([IO.File]::ReadAllText($path, $plain) -ceq $want)

    # Refusals: nothing written.
    $snapshot = @(Get-ChildItem -LiteralPath $dir -File | ForEach-Object { '{0} {1}' -f $_.Name, [IO.File]::ReadAllText($_.FullName) })
    $out = Invoke-Reader -Root $tmp -Mark 20990101-000000 2026-11-06
    Test-Case 'an unknown stamp: no note' ($out[0] -match 'no note 20990101-000000 .*nothing written')
    $out = Invoke-Reader -Root $tmp -Mark ../x 2026-11-06
    Test-Case 'a stamp that does not read: refused' ($out[0] -match 'not a feedback stamp')
    $out = Invoke-Reader -Root $tmp -Mark 20261105-201720 tomorrow
    Test-Case 'a date that does not read: refused' ($out[0] -match 'not a date')
    Test-Case 'exit 0 on a refusal' ($LASTEXITCODE -eq 0)
    $after = @(Get-ChildItem -LiteralPath $dir -File | ForEach-Object { '{0} {1}' -f $_.Name, [IO.File]::ReadAllText($_.FullName) })
    Test-Case 'nothing written by a refusal' (($snapshot -join "`n") -ceq ($after -join "`n"))
    Test-Case 'no file added or removed' (@(Get-ChildItem -LiteralPath $dir -File).Count -eq $before)

    # A folder without feedback/.
    $none = Invoke-Reader -Root $empty
    Test-Case 'no folder: said, zero, exit 0' ($LASTEXITCODE -eq 0 -and $none[0] -match 'no feedback folder' -and $none[-1] -eq 'feedback: 0 notes, 0 unread, 0 sent')

    # -Archive: a read note of a closed month moves with its picture; an unread one and the current month stay.
    $arch = Join-Path $tmp 'archived'
    $adir = Join-Path $arch 'feedback'
    New-Item -ItemType Directory -Path $adir -Force | Out-Null
    $last = (Get-Date).AddMonths(-1)
    $sub = $last.ToString('yyyy-MM')
    $closedRead = $last.ToString('yyyyMM') + '01-101010'
    $closedUnread = $last.ToString('yyyyMM') + '01-111111'
    $current = (Get-Date).ToString('yyyyMMdd') + '-121212'
    $readText = New-Note '10:10:10' 'Plan' 'the app' '2026-11-06' @('Read and answered') @('- route: plan') "`n"
    foreach ($s in $closedRead, $current) { [IO.File]::WriteAllText((Join-Path $adir "$s.md"), $readText, $plain) }
    [IO.File]::WriteAllText((Join-Path $adir "$closedUnread.md"), (New-Note '11:11:11' 'Plan' 'the app' 'not yet' @('Not read yet') @('- route: plan') "`n"), $plain)
    foreach ($s in $closedRead, $closedUnread, $current) { [IO.File]::WriteAllBytes((Join-Path $adir "$s.png"), [byte[]] (137, 80, 78, 71)) }
    $out = Invoke-Reader -Root $arch -Archive
    $done = Join-Path (Join-Path $adir 'done') $sub
    Test-Case 'the archive: a closed month read note moved with its picture, its words kept' ((Test-Path -LiteralPath (Join-Path $done "$closedRead.png")) -and
        ([IO.File]::ReadAllText((Join-Path $done "$closedRead.md"), $plain) -ceq $readText) -and -not (Test-Path -LiteralPath (Join-Path $adir "$closedRead.md")) -and -not (Test-Path -LiteralPath (Join-Path $adir "$closedRead.png")))
    Test-Case 'the archive: an unread note and the current month stay' ((Test-Path -LiteralPath (Join-Path $adir "$closedUnread.md")) -and (Test-Path -LiteralPath (Join-Path $adir "$closedUnread.png")) -and
        (Test-Path -LiteralPath (Join-Path $adir "$current.md")) -and (Test-Path -LiteralPath (Join-Path $adir "$current.png")))
    Test-Case 'the archive says what it moved, one line and the count' ($out.Count -eq 2 -and $out[0] -eq "read_feedback: $closedRead moved to feedback/done/$sub/ (its .md and its .png)" -and $out[1] -eq 'read_feedback: 1 note archived')
    $sum = Invoke-Reader -Root $arch -Summary
    Test-Case 'the archive: the listing reads the root only' ($sum[0] -eq 'feedback: 2 notes, 1 unread, 0 sent')
}
finally {
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
}

if ($script:failed.Count) {
    $script:failed | ForEach-Object { Write-Output "FAILED: $_" }
    Write-Output ('read_feedback: {0} of {1} checks failed' -f $script:failed.Count, $script:checks)
    exit 1
}
Write-Output 'what the reader printed on the made-up folder:'
$all | ForEach-Object { Write-Output "  $_" }
Write-Output ('read_feedback: ALL GREEN ({0} checks)' -f $script:checks)
exit 0
