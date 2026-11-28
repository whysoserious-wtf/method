<#
.SYNOPSIS
    The gate of unitconv: every part's cases, then the table's shape; the first red stops.

.DESCRIPTION
    Runs, in order, each in its own process:
      1. convert/test_convert.ps1   (the conversion's cases)
      2. cli/test_cli.ps1           (the command line's cases)
      3. the table                  (every row of status.yaml has a stage, an edits and a path that
                                     exists; a part's folder holds its README, CONTRACT, VALIDATION)
    Ends on `verify: ALL GREEN`, exit 0; or `FAILED: <step>`, exit 1.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1
#>
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

foreach ($step in 'convert\test_convert.ps1', 'cli\test_cli.ps1') {
    Write-Output ('== ' + $step)
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root $step)
    if ($LASTEXITCODE -ne 0) { Write-Output ('FAILED: ' + $step); exit 1 }
}

Write-Output '== the table'
$bad = @()
$rows = 0
foreach ($l in [IO.File]::ReadAllLines((Join-Path $root 'status.yaml'))) {
    if ($l -notmatch '^\s{2}([\w-]+):\s*\{(.*)\}\s*$') { continue }
    $name = $Matches[1]; $body = $Matches[2]; $rows++
    foreach ($key in 'stage', 'edits', 'path') { if ($body -notmatch ('\b' + $key + ':\s*[^,}\s]')) { $bad += ('{0}: no {1}' -f $name, $key) } }
    if ($body -match '\bedits:\s*(\w+)' -and $Matches[1] -notin @('open', 'auto', 'ask', 'locked')) { $bad += ('{0}: edits {1} is not open, auto, ask or locked' -f $name, $Matches[1]) }
    if ($body -notmatch '\bpath:\s*([^,}\s]+)') { continue }
    $full = Join-Path $root $Matches[1]
    if (-not (Test-Path -LiteralPath $full)) { $bad += ('{0}: its path {1} does not exist' -f $name, $Matches[1]); continue }
    if (Test-Path -LiteralPath $full -PathType Container) {
        foreach ($doc in 'README.md', 'CONTRACT.md', 'VALIDATION.md') { if (-not (Test-Path -LiteralPath (Join-Path $full $doc))) { $bad += ('{0}: no {1}' -f $name, $doc) } }
    }
}
if (-not $rows) { $bad += 'status.yaml holds no row' }
if ($bad.Count) { $bad | ForEach-Object { '  ' + $_ }; Write-Output 'FAILED: the table'; exit 1 }
Write-Output ('table: {0} rows, every path there, every part with its three documents' -f $rows)
Write-Output 'verify: ALL GREEN'
exit 0
