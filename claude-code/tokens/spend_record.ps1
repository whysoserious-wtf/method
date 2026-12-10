<#
.SYNOPSIS
    spend_record.ps1 - the spend record: one line a finished day of what the machine's agents cost at the API's
    list prices, appended to a record file that keeps every day once written.

.DESCRIPTION
    Runs usage.ps1 beside it (-Quiet, its files written under <repository>/target/spend-record/) and reads the
    usage.tsv it writes: every message of the machine, every project, by day, model, thread or pass. For each
    finished day (before today) that the record does not hold yet, oldest first, it appends one line, its fields
    separated by " | ":

        <day> | $<total> | <model> $<dollars>, <model> $<dollars> ... | main $<dollars> | passes $<dollars> | in <tokens> | out <tokens>

    The models are listed the largest first, then by name. "main" is the threads' own messages, "passes" the
    sub-agents' (usage.ps1's `pass` column). "in" is the input, the cache written and the cache read together;
    "out" is the output. A model the price table does not have counts $0.00 and is named in usage.ps1's line
    `rates: no rate for <model>, counted at $0`, printed here as well. Dollars and tokens in the invariant culture.

    A day already in the record (its first field) is never written again, whatever its figures would be now: the
    file is only appended to. Today is never written: it is not finished. A first run writes every day the
    transcripts still hold.

    The record: local/logs/spend-<machine>.log of the repository this script sits in, the machine's name as
    the asks log of that folder takes it ($env:COMPUTERNAME); -Out <file> for another place.
    Writes that file, and usage.ps1's files under target/spend-record/; nothing else.

    Run: powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/tokens/spend_record.ps1 [-Out <file>] [-Today <yyyy-MM-dd>]
    -Today: the day taken as today (the cases name it); empty, the machine's date.

    Prints usage.ps1's warnings, then one line: "spend record: <n> day(s) added -> <file>".
    Exit code: 0 when the record is up to date; 1 when usage.ps1 failed or its output could not be read, the
    record left as it was.
#>
param([string] $Out = '', [string] $Today = '')
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
# The script sits in claude-code/tokens/: the repository is two levels up.
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

if ($Out) { $record = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out) }
else { $record = Join-Path $root ('local\logs\spend-{0}.log' -f $env:COMPUTERNAME) }
if (-not $Today) { $Today = (Get-Date).ToString('yyyy-MM-dd', $inv) }
if ($Today -notmatch '^\d{4}-\d{2}-\d{2}$') { Write-Host ('spend record: -Today must be a day, yyyy-MM-dd: {0}' -f $Today); exit 1 }

$work = Join-Path $root 'target\spend-record'
$usage = Join-Path $PSScriptRoot 'usage.ps1'
# usage.ps1 ends on `exit`, so it runs in its own process; its warnings are passed on, its own summary line is not
$ErrorActionPreference = 'Continue'
$said = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $usage -Quiet -Root $root -Out $work 2>&1 | ForEach-Object { "$_" })
$code = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
foreach ($l in $said) { if ($l -notmatch '^usage: \d+ rows, ') { Write-Host $l } }
$tsv = Join-Path $work 'usage.tsv'
if ($code -ne 0 -or -not (Test-Path -LiteralPath $tsv)) {
    Write-Host ('spend record: the usage log failed (exit {0}), nothing written -> {1}' -f $code, $record)
    exit 1
}

# The days the record holds: the first field of each line.
$held = @{}
$existing = ''
if (Test-Path -LiteralPath $record) {
    $existing = [IO.File]::ReadAllText($record)
    foreach ($l in ($existing -split "`n")) { if ($l -match '^(\d{4}-\d{2}-\d{2}) \|') { $held[$Matches[1]] = $true } }
}

# The machine's rows by day: day, project, model, messages, input, cache_write, cache_read, output, cost_usd, here, pass, cache_write_5m.
$days = @{}
$lines = @([IO.File]::ReadAllLines($tsv))
for ($i = 1; $i -lt $lines.Count; $i++) {
    $f = $lines[$i] -split "`t"
    if ($f.Count -lt 11) { continue }
    $day = $f[0]
    if ($day -notmatch '^\d{4}-\d{2}-\d{2}$') { continue }
    if ([string]::CompareOrdinal($day, $Today) -ge 0 -or $held.ContainsKey($day)) { continue }
    if (-not $days.ContainsKey($day)) { $days[$day] = [pscustomobject]@{ Total = 0.0; Models = @{}; Main = 0.0; Passes = 0.0; In = [int64]0; Out = [int64]0 } }
    $d = $days[$day]
    $cost = [double]::Parse($f[8], $inv)
    $d.Total += $cost
    if (-not $d.Models.ContainsKey($f[2])) { $d.Models[$f[2]] = 0.0 }
    $d.Models[$f[2]] += $cost
    if ($f[10] -eq 'true') { $d.Passes += $cost } else { $d.Main += $cost }
    $d.In += [int64] $f[4] + [int64] $f[5] + [int64] $f[6]
    $d.Out += [int64] $f[7]
}

function DollarsOf([double] $n) { return '$' + [math]::Round($n, 2).ToString('0.00', $inv) }
$added = New-Object System.Collections.Generic.List[string]
foreach ($day in ($days.Keys | Sort-Object)) {
    $d = $days[$day]
    $models = @($d.Models.GetEnumerator() | Sort-Object @{ Expression = { [math]::Round($_.Value, 2) }; Descending = $true }, @{ Expression = { $_.Key }; Descending = $false } | ForEach-Object { '{0} {1}' -f $_.Key, (DollarsOf $_.Value) })
    $added.Add((@($day, (DollarsOf $d.Total), ($models -join ', '), ('main ' + (DollarsOf $d.Main)), ('passes ' + (DollarsOf $d.Passes)), ('in ' + $d.In.ToString($inv)), ('out ' + $d.Out.ToString($inv))) -join ' | '))
}

if ($added.Count) {
    $dir = Split-Path -Parent $record
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $text = ($added -join "`n") + "`n"
    if ($existing.Length -and -not $existing.EndsWith("`n")) { $text = "`n" + $text }
    [IO.File]::AppendAllText($record, $text, (New-Object System.Text.UTF8Encoding($false)))
}
$word = 'days'; if ($added.Count -eq 1) { $word = 'day' }
Write-Host ('spend record: {0} {1} added -> {2}' -f $added.Count, $word, $record)
exit 0
