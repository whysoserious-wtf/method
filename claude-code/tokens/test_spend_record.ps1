<#
.SYNOPSIS
    test_spend_record.ps1 - the cases of spend_record.ps1, run by the gate, over made-up transcripts under
    target/spend-test/: never the real transcripts, never the real local/logs/.

.DESCRIPTION
    The transcripts' folder is named by CLAUDE_CONFIG_DIR for the cases' runs, then put back. Each run names its
    record with -Out and its day with -Today, so a case reads the same any day; one case runs a copy of the
    scripts under target/spend-test/repo/ to see the record's default place, inside that copy.
    Prints a FAIL line for each case that fails, then one line: "spend record: ALL GREEN (n cases)" or
    "spend record: n of m cases failed". Exit code 0 when green, 1 otherwise.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/tokens/test_spend_record.ps1
#>
$ErrorActionPreference = 'Stop'
# The script sits in claude-code/tokens/: the repository is two levels up.
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$base = Join-Path $root 'target\spend-test'
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
New-Item -ItemType Directory -Path $base | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding($false)

$script:n = 0; $script:failed = 0
function Check([string] $name, [bool] $ok, [string] $got = '') {
    $script:n++
    if (-not $ok) { $script:failed++; Write-Host ("FAIL {0}{1}" -f $name, $(if ($got) { " (got: $got)" } else { '' })) }
}
function Put([string] $path, [string[]] $lines) {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [IO.File]::WriteAllText($path, (($lines -join "`n") + "`n"), $utf8)
}
function LinesOf([string] $path) {
    if (-not (Test-Path -LiteralPath $path)) { return @() }
    return @([IO.File]::ReadAllLines($path) | Where-Object { $_ })
}
# One run of a copy of the script: its printed lines and its exit code.
function RunOf([string] $script, [string[]] $arguments) {
    $ErrorActionPreference = 'Continue'
    $said = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $script @arguments 2>&1 | ForEach-Object { "$_" })
    return [pscustomobject]@{ Said = $said; Code = $LASTEXITCODE }
}

# The made-up machine: a thread and its pass over four days, the last one the day taken as today. The hour is
# mid-day in UTC so the local day is the same in every time zone of a working machine.
$msg = '{{"type":"assistant","sessionId":"s1","timestamp":"{0}T11:{1}:00.000Z",{2}"message":{{"id":"msg_{3}","model":"{4}","usage":{{"input_tokens":{5},"cache_creation_input_tokens":{6},"cache_read_input_tokens":{7},"output_tokens":{8}}}}}}}'
$projects = Join-Path $base 'home\.claude\projects\C--work-fixture'
$thread = Join-Path $projects 's1.jsonl'
$pass = Join-Path $projects 's1\subagents\agent-a1.jsonl'
$threadLines = @(
    ($msg -f '2026-01-10', '00', '', 'T1', 'claude-opus-5-5', 1000000, 0, 0, 100000),
    ($msg -f '2026-01-11', '00', '', 'T2', 'claude-opus-5-5', 1000000, 0, 0, 100000),
    ($msg -f '2026-01-11', '01', '', 'T3', 'claude-mystery-9', 500000, 0, 0, 50000),
    ($msg -f '2026-01-12', '00', '', 'T4', 'claude-opus-5-5', 500000, 0, 0, 50000),
    ($msg -f '2026-01-13', '00', '', 'T5', 'claude-opus-5-5', 1000000, 0, 0, 100000)
)
Put $thread $threadLines
Put $pass @(($msg -f '2026-01-10', '05', '"isSidechain":true,', 'P1', 'claude-sonnet-5-5', 500000, 250000, 1000000, 100000))

$prevConfig = $env:CLAUDE_CONFIG_DIR
$env:CLAUDE_CONFIG_DIR = Join-Path $base 'home\.claude'
$spend = Join-Path $PSScriptRoot 'spend_record.ps1'
$rec = Join-Path $base 'spend.log'
$day10 = '2026-01-10 | $9.10 | opus-5-5 $6.00, sonnet-5-5 $3.10 | main $6.00 | passes $3.10 | in 2750000 | out 200000'
$day11 = '2026-01-11 | $6.00 | opus-5-5 $6.00, mystery-9 $0.00 | main $6.00 | passes $0.00 | in 1500000 | out 150000'
$day12 = '2026-01-12 | $3.00 | opus-5-5 $3.00 | main $3.00 | passes $0.00 | in 500000 | out 50000'
$day13 = '2026-01-13 | $6.00 | opus-5-5 $6.00 | main $6.00 | passes $0.00 | in 1000000 | out 100000'

try {
    # a first run writes every finished day, oldest first, each on its fields
    $r = RunOf $spend @('-Out', $rec, '-Today', '2026-01-13')
    $got = LinesOf $rec
    Check 'a first run writes every finished day, oldest first, the models the largest first, the main thread and the passes apart' (($r.Code -eq 0) -and ($got.Count -eq 3) -and ($got[0] -ceq $day10) -and ($got[1] -ceq $day11) -and ($got[2] -ceq $day12)) (($got + $r.Said) -join ' / ')
    Check 'a first run says how many days it added and where the record is' (@($r.Said | Where-Object { $_ -ceq ('spend record: 3 days added -> ' + $rec) }).Count -eq 1) ($r.Said -join ' / ')
    Check 'today is not written: it is not finished' (@($got | Where-Object { $_.StartsWith('2026-01-13') }).Count -eq 0) ($got -join ' / ')
    Check 'a model without a price is counted at $0 and named, as the page counts it' (($got.Count -ge 2) -and $got[1].Contains('mystery-9 $0.00') -and (@($r.Said | Where-Object { $_ -ceq 'rates: no rate for mystery-9, counted at $0' }).Count -eq 1)) ($r.Said -join ' / ')

    # a second run the same day adds nothing, the file byte for byte
    $before = [IO.File]::ReadAllBytes($rec)
    $r = RunOf $spend @('-Out', $rec, '-Today', '2026-01-13')
    $after = [IO.File]::ReadAllBytes($rec)
    Check 'a second run adds nothing and leaves the record byte for byte' (($r.Code -eq 0) -and ([Convert]::ToBase64String($before) -eq [Convert]::ToBase64String($after)) -and (@($r.Said | Where-Object { $_ -ceq ('spend record: 0 days added -> ' + $rec) }).Count -eq 1)) ($r.Said -join ' / ')

    # a day already written keeps its line, even when the transcripts now give it other figures
    Put $thread ($threadLines + @(($msg -f '2026-01-12', '30', '', 'T6', 'claude-opus-5-5', 1000000, 0, 0, 100000)))
    # the next day finished: one line added, at the end
    $r = RunOf $spend @('-Out', $rec, '-Today', '2026-01-14')
    $got = LinesOf $rec
    Check 'a new finished day adds one line, at the end' (($r.Code -eq 0) -and ($got.Count -eq 4) -and ($got[3] -ceq $day13) -and (@($r.Said | Where-Object { $_ -ceq ('spend record: 1 day added -> ' + $rec) }).Count -eq 1)) (($got + $r.Said) -join ' / ')
    Check 'a day already in the record is left as it is, though its figures would differ' (($got.Count -ge 3) -and ($got[2] -ceq $day12)) ($got -join ' / ')

    # a record that already holds a day with other figures, written by hand: kept, the other days added after it
    $seeded = Join-Path $base 'seeded.log'
    Put $seeded @('2026-01-11 | $1.00 | opus-5-5 $1.00 | main $1.00 | passes $0.00 | in 1 | out 1')
    $r = RunOf $spend @('-Out', $seeded, '-Today', '2026-01-13')
    $got = LinesOf $seeded
    Check 'a record holding a day keeps that line and adds only the days it lacks' (($r.Code -eq 0) -and ($got.Count -eq 3) -and $got[0].StartsWith('2026-01-11 | $1.00 |') -and $got[1].StartsWith('2026-01-10 |') -and $got[2].StartsWith('2026-01-12 |')) (($got + $r.Said) -join ' / ')

    # without -Out, the record is local/logs/spend-<machine>.log of the repository the script sits in (a copy here)
    $copy = Join-Path $base 'repo'
    New-Item -ItemType Directory -Path (Join-Path $copy 'claude-code\tokens') -Force | Out-Null
    foreach ($f in 'spend_record.ps1', 'usage.ps1', 'rates.ps1') { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $f) -Destination (Join-Path $copy ('claude-code\tokens\' + $f)) }
    $r = RunOf (Join-Path $copy 'claude-code\tokens\spend_record.ps1') @('-Today', '2026-01-13')
    $default = Join-Path $copy ('local\logs\spend-{0}.log' -f $env:COMPUTERNAME)
    Check 'without -Out the record is local/logs/spend-<machine>.log of the repository the script sits in' (($r.Code -eq 0) -and ((LinesOf $default).Count -eq 3) -and (@($r.Said | Where-Object { $_ -ceq ('spend record: 3 days added -> ' + $default) }).Count -eq 1)) ($r.Said -join ' / ')
} finally {
    if ($null -ne $prevConfig) { $env:CLAUDE_CONFIG_DIR = $prevConfig } else { Remove-Item Env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue }
}

if ($script:failed) { Write-Host ("spend record: {0} of {1} cases failed (the fixtures kept: {2})" -f $script:failed, $script:n, $base); exit 1 }
Remove-Item -LiteralPath $base -Recurse -Force
Write-Host ("spend record: ALL GREEN ({0} cases)" -f $script:n)
exit 0
