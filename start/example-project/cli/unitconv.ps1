<#
.SYNOPSIS
    The command line: `unitconv.ps1 <value> <from> <to>` prints `<value> <from> = <result> <to>`.

.DESCRIPTION
    The result rounded to four decimals, the invariant culture (a dot, whatever the machine).
    `unitconv.ps1 -List` prints the units known, one line. A wrong call prints one line saying why, exit 1.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File cli/unitconv.ps1 12 km mi
#>
param([string] $Value = '', [string] $From = '', [string] $To = '', [switch] $List)
. (Join-Path $PSScriptRoot '..\convert\convert.ps1')
$inv = [Globalization.CultureInfo]::InvariantCulture
if ($List) { Write-Output ('units: ' + ((Get-UnitNames) -join ' ')); exit 0 }
$v = 0.0
if (-not [double]::TryParse($Value, [Globalization.NumberStyles]::Float, $inv, [ref] $v) -or -not $From -or -not $To) {
    Write-Output 'unitconv: usage: unitconv.ps1 <value> <from> <to>, or -List'
    exit 1
}
try { $r = Convert-Unit $v $From $To }
catch { Write-Output ('unitconv: ' + $_.Exception.Message); exit 1 }
Write-Output ('{0} {1} = {2} {3}' -f $v.ToString($inv), $From, [math]::Round($r, 4).ToString($inv), $To)
exit 0
