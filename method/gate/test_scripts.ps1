<#
.SYNOPSIS
    The cases of check_scripts.ps1 over made-up scripts under target/scripts-test/, then the check itself over
    the scripts of the repository.

.DESCRIPTION
    Each case writes one script, runs check_scripts.ps1 -Paths on it, and looks at the exit code and the line
    named: a clean script passes; an operator Windows PowerShell 5.1 lacks is a parse finding; a file in UTF-8
    without its byte order mark holding an accent is an encoding finding, the same file with its mark passes;
    a script opening on code, or on # lines, is a help finding; `&&` inside a string passes. Ends on
    `scripts cases: ALL GREEN (<n> cases)`, then runs the check over the repository; exit 1 on a failed case
    or a red check.

.PARAMETER Root
    The repository to read. Default: the one this script sits in (two levels up).

.NOTES
    Windows PowerShell 5.1. Writes under target/scripts-test/ only. The source stays ASCII.
#>
[CmdletBinding()]
param([string] $Root)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
$check = Join-Path $PSScriptRoot 'check_scripts.ps1'
$base = Join-Path $repoRoot 'target\scripts-test'
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
New-Item -ItemType Directory -Force -Path $base | Out-Null
$plain = New-Object System.Text.UTF8Encoding($false)
$marked = New-Object System.Text.UTF8Encoding($true)

function Run([string] $name, [string] $text, $encoding) {
    [IO.File]::WriteAllText((Join-Path $base $name), $text, $encoding)
    $ErrorActionPreference = 'Continue'
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $check -Root $base -Paths $name 2>&1
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    return [pscustomobject] @{ code = $code; text = (@($out | ForEach-Object { "$_" }) -join "`n") }
}
$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok, $r) {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: ' + $name); Write-Output ('    ' + $r.text) }
}
$help = "<#`r`n.SYNOPSIS`r`n    A made-up script.`r`n#>`r`n"
$accent = [string] [char] 0xE9

$r = Run 'clean.ps1' ($help + "param([string] `$Name)`r`nWrite-Output ('hello ' + `$Name)`r`n") $plain
Case 'a clean script passes, its count in the green line' ($r.code -eq 0 -and $r.text -match 'scripts: 1 scripts read as written, each on its help block') $r
$r = Run 'chain.ps1' ($help + "git status && git log`r`n") $plain
Case 'an operator 5.1 lacks is named with its line' ($r.code -eq 1 -and $r.text -match 'chain\.ps1:5: parse: ') $r
$r = Run 'accent.ps1' ($help + "Write-Output 'caf" + $accent + "'`r`n") $plain
Case 'an accent in UTF-8 without its mark is named with its line' ($r.code -eq 1 -and $r.text -match 'accent\.ps1:5: encoding: ') $r
$r = Run 'marked.ps1' ($help + "Write-Output 'caf" + $accent + "'`r`n") $marked
Case 'the same accent with its byte order mark passes' ($r.code -eq 0) $r
$r = Run 'code.ps1' ("param([string] `$Name)`r`n" + $help + "Write-Output `$Name`r`n") $plain
Case 'a script opening on code is named' ($r.code -eq 1 -and $r.text -match 'code\.ps1:1: help: opens on code') $r
$r = Run 'hashes.ps1' ("# A made-up script.`r`n# What it prints.`r`nWrite-Output 1`r`n") $plain
Case 'a script opening on # lines is named' ($r.code -eq 1 -and $r.text -match 'hashes\.ps1:1: help: opens on # lines') $r
$r = Run 'string.ps1' ($help + "`$line = 'git status && git log'`r`nif (`$line -match '&&') { Write-Output 'a chain' }`r`n") $plain
Case 'a text holding && inside a string passes' ($r.code -eq 0) $r

if ($script:failed.Count) {
    Write-Output ('scripts cases: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('scripts cases: ALL GREEN ({0} cases)' -f $script:cases)

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $check -Root $repoRoot
exit $LASTEXITCODE
