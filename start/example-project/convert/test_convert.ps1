<#
.SYNOPSIS
    The cases of convert.ps1. Ends on `convert: ALL GREEN (<n> cases)`, or the cases that failed and exit 1.
#>
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'convert.ps1')
$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok) {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: ' + $name) }
}
function Near([double] $a, [double] $b) { return [math]::Abs($a - $b) -lt 1e-6 }
function Throws([scriptblock] $s, [string] $word) {
    try { & $s; return $false } catch { return $_.Exception.Message.Contains($word) }
}

Case 'a length: 1 km is 1000 m' (Near (Convert-Unit 1 km m) 1000)
Case 'a length: 1 mi is 1.609344 km' (Near (Convert-Unit 1 mi km) 1.609344)
Case 'a mass: 1 lb is 453.59237 g' (Near (Convert-Unit 1 lb g) 453.59237)
Case 'a time: 90 min is 1.5 h' (Near (Convert-Unit 90 min h) 1.5)
Case 'a temperature: 100 C is 212 F' (Near (Convert-Unit 100 C F) 212)
Case 'a temperature: 0 K is -273.15 C' (Near (Convert-Unit 0 K C) -273.15)
Case 'the same unit gives the value back' (Near (Convert-Unit 42 kg kg) 42)
Case 'an unknown unit is named' (Throws { Convert-Unit 1 parsec m } 'unknown unit: parsec')
Case 'two kinds are refused with both named' (Throws { Convert-Unit 1 kg m } 'kg is a mass, m a length')
Case 'below absolute zero is refused' (Throws { Convert-Unit -500 C K } 'below absolute zero')

if ($script:failed.Count) {
    Write-Output ('convert: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('convert: ALL GREEN ({0} cases)' -f $script:cases)
exit 0
