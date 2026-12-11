<#
.SYNOPSIS
    Brings the API's list prices into rates.ps1 from the public pricing page, so no rate is typed by hand.

.DESCRIPTION
    Reads platform.claude.com/docs/en/about-claude/pricing.md, the first table under "## Model pricing", and
    compares it with the table of rates.ps1: one line a model, the same, changed, new, or gone from the page;
    then the ids the last usage run could not price. Writes nothing without -Write. With -Write, rewrites only
    the block between the two marker lines of rates.ps1 (the rows and $ratesRead), whole or not at all.
    A page it cannot read whole is refused: one line saying why, exit 1, the file as it was.
    The kinds: input = base input, cache_write = the 1h cache writes, cache_write_5m = the 5m cache writes,
    cache_read = cache hits and refreshes, output = output tokens. A price keeps every digit
    the page gives. A tier "for prompts over ..." is skipped, the tier "up to" kept.
    A key of the file that the page does not list keeps its price, in a group of its own.

.PARAMETER Write
    Write the page's rates into the rates file. Without it, nothing is written.

.PARAMETER From
    Read the page from this file in place of the network.

.PARAMETER RatesFile
    The rates file to compare and write. Default: rates.ps1 beside this script.

.PARAMETER Usage
    The last usage run's JSON, for its unpriced ids. Default: target/usage.json of this repository.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/tokens/update_rates.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/tokens/update_rates.ps1 -Write

.NOTES
    Windows PowerShell 5.1 compatible. One download: the pricing page. Exit 0 read (and written), 1 refused.
#>
[CmdletBinding()]
param(
    [switch] $Write,
    [string] $From,
    [string] $RatesFile,
    [string] $Usage
)

$ErrorActionPreference = 'Stop'
$url = 'https://platform.claude.com/docs/en/about-claude/pricing.md'
$inv = [Globalization.CultureInfo]::InvariantCulture
# The paths given are read from the caller's folder (.NET's own calls below would read them from the process's).
function FullOf([string] $p) { return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($p) }
if ($From) { $From = FullOf $From }
if ($RatesFile) { $RatesFile = FullOf $RatesFile } else { $RatesFile = Join-Path $PSScriptRoot 'rates.ps1' }
if ($Usage) { $Usage = FullOf $Usage } else { $Usage = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'target/usage.json' }
$beginMark = '# -- the rates: update_rates.ps1 writes from here to the end line; a change by hand here is lost at its next write --'
$endMark = '# -- the rates: end --'
$kinds = @('input', 'cache_write', 'cache_write_5m', 'cache_read', 'output')
$ratesName = Split-Path -Leaf $RatesFile

function Refuse([string] $why) {
    Write-Host ("update_rates: refused, {0}; {1} unchanged" -f $why, $ratesName)
    exit 1
}

# -- the page -------------------------------------------------------------------------------------------------
$text = $null
if ($From) {
    if (-not (Test-Path -LiteralPath $From)) { Refuse ("no file {0}" -f $From) }
    $text = [IO.File]::ReadAllText($From, (New-Object System.Text.UTF8Encoding($false)))
} else {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $resp = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 30
        $text = [Text.Encoding]::UTF8.GetString($resp.RawContentStream.ToArray())
    } catch {
        Refuse ("no answer from {0} ({1})" -f $url, $_.Exception.Message)
    }
}
$lines = @($text -split '\r?\n')

$at = -1
for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^##\s+Model pricing\s*$') { $at = $i; break } }
if ($at -lt 0) { Refuse 'the heading "## Model pricing" not found' }
$i = $at + 1
while ($i -lt $lines.Count -and -not $lines[$i].TrimStart().StartsWith('|')) {
    if ($lines[$i] -match '^#{1,2}\s') { Refuse 'no table under "## Model pricing" before the next heading' }
    $i++
}
if ($i -ge $lines.Count) { Refuse 'no table under "## Model pricing"' }

function Cells([string] $line) {
    $t = $line.Trim()
    if ($t.StartsWith('|')) { $t = $t.Substring(1) }
    if ($t.EndsWith('|')) { $t = $t.Substring(0, $t.Length - 1) }
    return @($t.Split('|') | ForEach-Object { $_.Trim() })
}
$want = @('Model', 'Base input tokens', '5m cache writes', '1h cache writes', 'Cache hits and refreshes', 'Output tokens')
$head = Cells $lines[$i]
if (($head -join '|') -ne ($want -join '|')) { Refuse ("the table's header is not the six columns expected: {0}" -f $lines[$i].Trim()) }
$i++
if ($i -ge $lines.Count -or $lines[$i] -notmatch '^\s*\|[\s:|-]+\|\s*$') { Refuse "the table's header has no separator line" }
$i++

function Price([string] $cell, [string] $line) {
    $c = ($cell -replace '<sup>.*?</sup>', '').Trim()
    if ($c -notmatch '^\$(\d+(?:\.\d+)?) / MTok$') { Refuse ("a price that is not a number: '{0}' in {1}" -f $cell, $line.Trim()) }
    return [decimal]::Parse($Matches[1], $inv)
}

$page = [ordered]@{}; $names = @{}; $skipped = @()
while ($i -lt $lines.Count -and $lines[$i].TrimStart().StartsWith('|')) {
    $line = $lines[$i]; $i++
    $c = Cells $line
    if ($c.Count -ne 6) { Refuse ("a row without six cells: {0}" -f $line.Trim()) }
    $name = ($c[0] -replace '<sup>.*?</sup>', '').Trim()
    $note = ''
    if ($name -match '^(.*?)\s*\((.*)\)\s*$') { $name = $Matches[1].Trim(); $note = $Matches[2] }
    if ($name -notmatch '^Claude ([A-Za-z]+) (\d+(?:\.\d+)*)$') { Refuse ("a model name it cannot key: '{0}'" -f $c[0]) }
    $key = $Matches[1].ToLowerInvariant() + '-' + ($Matches[2] -replace '\.', '-')
    if ($note -match '^for prompts over\b') { $skipped += ("{0} ({1})" -f $name, $note); continue }
    if ($page.Contains($key)) { Refuse ("two rows give the key {0}" -f $key) }
    $page[$key] = [ordered]@{ input = (Price $c[1] $line); cache_write = (Price $c[3] $line); cache_write_5m = (Price $c[2] $line); cache_read = (Price $c[4] $line); output = (Price $c[5] $line) }
    $names[$key] = $name
    if ($note -match '^for prompts up to\b') { $names[$key] = "{0} ({1})" -f $name, $note }
}
if ($page.Count -lt 5) { Refuse ("only {0} rows read in the table, five at least expected" -f $page.Count) }

# -- the rates file ---------------------------------------------------------------------------------------------
if (-not (Test-Path -LiteralPath $RatesFile)) { Refuse ("no rates file {0}" -f $RatesFile) }
$bytes = [IO.File]::ReadAllBytes($RatesFile)
$bom = ($bytes.Count -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
$enc = New-Object System.Text.UTF8Encoding($bom)
$body = [Text.Encoding]::UTF8.GetString($bytes)
if ($bom) { $body = $body.Substring(1) }
$nl = "`n"; if ($body.Contains("`r`n")) { $nl = "`r`n" }
$flines = @($body -split '\r?\n')
$b = [array]::IndexOf($flines, $beginMark); $e = [array]::IndexOf($flines, $endMark)
if ($b -lt 0 -or $e -le $b) { Refuse ("the two marker lines not found in {0}" -f $ratesName) }
$old = [ordered]@{}
# a row with or without its five-minute write (a file without that column reads as none, said changed)
$rowRx = "^\s*'([^']+)'\s*=\s*\[ordered\]@\{\s*input\s*=\s*([\d.]+);\s*cache_write\s*=\s*([\d.]+);\s*(?:cache_write_5m\s*=\s*([\d.]+);\s*)?cache_read\s*=\s*([\d.]+);\s*output\s*=\s*([\d.]+)\s*\}\s*$"
for ($j = $b + 1; $j -lt $e; $j++) {
    $l = $flines[$j]
    if ($l -match "^\s*'") {
        if ($l -notmatch $rowRx) { Refuse ("a row of {0} not read: {1}" -f $ratesName, $l.Trim()) }
        $w5 = $null; if ($Matches[4]) { $w5 = [decimal]::Parse($Matches[4], $inv) }
        $old[$Matches[1]] = [ordered]@{ input = [decimal]::Parse($Matches[2], $inv); cache_write = [decimal]::Parse($Matches[3], $inv); cache_write_5m = $w5; cache_read = [decimal]::Parse($Matches[5], $inv); output = [decimal]::Parse($Matches[6], $inv) }
    }
}

# -- the comparison ---------------------------------------------------------------------------------------------
# A price as the page gives it, every digit kept ($0.0125 stays 0.0125), one decimal at least; none said "none".
function Num($d) { if ($null -eq $d) { return 'none' }; return ([decimal] $d).ToString('0.0###########', $inv) }
$changed = 0; $new = 0; $gone = @()
$w = 2 + (@($page.Keys) + @($old.Keys) | ForEach-Object { $_.Length } | Measure-Object -Maximum).Maximum
Write-Host ("pricing page: {0} models read{1}" -f $page.Count, $(if ($skipped) { ', skipped: ' + ($skipped -join ', ') } else { '' }))
foreach ($k in $page.Keys) {
    $p = $page[$k]
    if (-not $old.Contains($k)) {
        $new++
        Write-Host ("  new      {0}input {1}, write {2}, 5m write {3}, read {4}, output {5}" -f $k.PadRight($w), (Num $p.input), (Num $p.cache_write), (Num $p.cache_write_5m), (Num $p.cache_read), (Num $p.output))
        continue
    }
    $o = $old[$k]
    $diff = @($kinds | Where-Object { $o[$_] -ne $p[$_] } | ForEach-Object { "{0} {1} -> {2}" -f $_, (Num $o[$_]), (Num $p[$_]) })
    if ($diff.Count) { $changed++; Write-Host ("  changed  {0}{1}" -f $k.PadRight($w), ($diff -join ', ')) }
    else { Write-Host ("  same     {0}" -f $k) }
}
foreach ($k in $old.Keys) {
    if (-not $page.Contains($k)) { $gone += $k; Write-Host ("  gone     {0}no longer on the page, its price kept" -f $k.PadRight($w)) }
}

if (Test-Path -LiteralPath $Usage) {
    $un = @()
    try { $un = @((Get-Content -LiteralPath $Usage -Raw -Encoding UTF8 | ConvertFrom-Json).unpriced | Where-Object { $_ }) } catch { $un = @() }
    if ($un.Count) {
        Write-Host ("unpriced in the last usage run ({0}):" -f (Split-Path -Leaf $Usage))
        foreach ($k in $un) { Write-Host ("  {0}{1}" -f "$k".PadRight($w), $(if ($page.Contains("$k")) { 'the page prices it now' } else { 'the page does not price it' })) }
    } else { Write-Host 'unpriced in the last usage run: none' }
}

# -- the block --------------------------------------------------------------------------------------------------
$today = (Get-Date).ToString('yyyy-MM-dd', $inv)
# A row; a kept row with no five-minute write (gone from the page before the split) is written without one.
function RowLine([string] $k, $p) {
    $w5 = ''; if ($null -ne $p.cache_write_5m) { $w5 = 'cache_write_5m = {0} ' -f ((Num $p.cache_write_5m) + ';').PadRight(7) }
    return ("    {0} = [ordered]@{{ input = {1} cache_write = {2} {3}cache_read = {4} output = {5} }}" -f ("'" + $k + "'").PadRight($w), ((Num $p.input) + ';').PadRight(6), ((Num $p.cache_write) + ';').PadRight(6), $w5, ((Num $p.cache_read) + ';').PadRight(6), (Num $p.output))
}
$blk = New-Object System.Collections.Generic.List[string]
$blk.Add($beginMark)
$blk.Add(("`$ratesRead = '{0}'" -f $today))
$blk.Add('# Read on that day off the pricing page, its table "Model pricing": base input, 1h cache writes, 5m cache')
$blk.Add('# writes, cache hits and refreshes, output.')
foreach ($s in $skipped) { $blk.Add(("# Skipped: {0}; the model is priced at its tier up to it." -f $s)) }
$blk.Add('$rates = [ordered]@{')
foreach ($k in $page.Keys) { $blk.Add((RowLine $k $page[$k])) }
if ($gone.Count) {
    $blk.Add('    # No longer on the pricing page, kept at their last price for the transcripts that used them:')
    foreach ($k in $gone) { $blk.Add((RowLine $k $old[$k])) }
}
$blk.Add('}')
$blk.Add($endMark)

$out = New-Object System.Collections.Generic.List[string]
for ($j = 0; $j -lt $b; $j++) { $out.Add($flines[$j]) }
foreach ($l in $blk) { $out.Add($l) }
for ($j = $e + 1; $j -lt $flines.Count; $j++) { $out.Add($flines[$j]) }
$newBody = [string]::Join($nl, $out.ToArray())

$moves = $changed + $new
if (-not $Write) {
    Write-Host ("{0} would change ({1} changed, {2} new, {3} kept though gone from the page). Run with -Write to write them." -f $moves, $changed, $new, $gone.Count)
    exit 0
}
if ($newBody -eq $body) { Write-Host ("{0}: nothing to write, already the page's of {1}" -f $ratesName, $today); exit 0 }
$tmp = Join-Path (Split-Path -Parent ([IO.Path]::GetFullPath($RatesFile))) ('.tmp-rates-' + [guid]::NewGuid().ToString('N'))
try {
    [IO.File]::WriteAllText($tmp, $newBody, $enc)
    # A file just written can be held a moment by another reader (a scanner): the replace is tried again for about
    # two seconds before the write is refused, the file left as it was.
    for ($try = 1; ; $try++) {
        try { [IO.File]::Replace($tmp, [IO.Path]::GetFullPath($RatesFile), [NullString]::Value); break }
        catch { if ($try -ge 10) { throw }; Start-Sleep -Milliseconds 200 }
    }
} catch {
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
    Refuse ("the file could not be replaced ({0})" -f $_.Exception.Message)
}
Write-Host ("{0} written: {1} changed, {2} new, {3} kept though gone from the page, read {4}" -f $ratesName, $changed, $new, $gone.Count, $today)
exit 0
