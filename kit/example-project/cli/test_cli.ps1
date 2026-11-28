<#
.SYNOPSIS
    The cases of unitconv.ps1, each call in its own process. Ends on `cli: ALL GREEN (<n> cases)`, or the cases
    that failed and exit 1.
#>
$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot 'unitconv.ps1'
function Run([string[]] $a) {
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $cli @a 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; text = (@($out | ForEach-Object { "$_" }) -join "`n") }
}
$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok) {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: ' + $name) }
}

$r = Run @('12', 'km', 'mi')
Case 'a conversion prints one line, four decimals' ($r.code -eq 0 -and $r.text -eq '12 km = 7.4565 mi')
$r = Run @('1.5', 'h', 'min')
Case 'a decimal value is read with a dot' ($r.code -eq 0 -and $r.text -eq '1.5 h = 90 min')
$r = Run @('-List')
Case 'the list names the units' ($r.code -eq 0 -and $r.text -match '^units: .*\bkm\b.*\blb\b')
$r = Run @('ten', 'km', 'mi')
Case 'a value that is not a number: the usage, exit 1' ($r.code -eq 1 -and $r.text -match '^unitconv: usage')
$r = Run @('1', 'kg', 'm')
Case 'two kinds: the reason, exit 1' ($r.code -eq 1 -and $r.text -eq 'unitconv: kg is a mass, m a length: no conversion')

if ($script:failed.Count) {
    Write-Output ('cli: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('cli: ALL GREEN ({0} cases)' -f $script:cases)
exit 0
