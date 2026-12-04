<#
.SYNOPSIS
    Every script of the repository is one Windows PowerShell 5.1 reads as written, and it opens on its help
    block (method/CONTRACT.md C-5.4).

.DESCRIPTION
    The scripts are the .ps1 files git tracks in the repository; in a folder where git tracks none (a copy
    made from the kit, before its first commit), every .ps1 file but me/, target/, .git/ and vscode/.
    For each, three findings, one line each, `  <file>:<line>: <what>`:
      encoding   a character outside ASCII in a file without its UTF-8 byte order mark (5.1 reads such a
                 file in the system codepage, not as UTF-8)
      parse      an error of the language's own parser, run in this process (Windows PowerShell 5.1), on
                 the text decoded as 5.1 decodes the file: an operator 5.1 lacks is one
      help       the file does not open on a block comment holding `.SYNOPSIS` (blank lines before it
                 aside)
    Ends on `scripts: <n> scripts read as written, each on its help block` and exit 0, or on
    `scripts: <f> finding(s) in <m> of <n> scripts` and exit 1.

.PARAMETER Root
    The repository to read. Default: the one this script sits in (two levels up).

.PARAMETER Paths
    The files to read, relative to Root, in place of the tracked scripts (the cases use it).

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/check_scripts.ps1

.NOTES
    Windows PowerShell 5.1: under another edition it says so and exits 1, its parser not being the judge.
    Reads only. The source stays ASCII.
#>
[CmdletBinding()]
param(
    [string]   $Root,
    [string[]] $Paths
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
$repoRoot = $repoRoot.TrimEnd('\')

if ($PSVersionTable.PSEdition -ne 'Desktop' -or $PSVersionTable.PSVersion.Major -ne 5) {
    Write-Output ('scripts: run under Windows PowerShell 5.1 (powershell.exe), not {0} {1}' -f $PSVersionTable.PSEdition, $PSVersionTable.PSVersion)
    exit 1
}

function Get-TrackedScripts([string] $Top) {
    $ErrorActionPreference = 'Continue'
    $listed = @(& git.exe -C $Top ls-files -- '*.ps1' 2>$null | ForEach-Object { "$_" } | Where-Object { $_ })
    $ErrorActionPreference = 'Stop'
    if ($LASTEXITCODE -eq 0 -and $listed.Count) { return @($listed | ForEach-Object { $_.Replace('/', '\') }) }
    $skip = '^(me|target|\.git|vscode)(\\|$)'
    return @(Get-ChildItem -LiteralPath $Top -Recurse -File -Force -Filter '*.ps1' | ForEach-Object { $_.FullName.Substring($Top.Length + 1) } | Where-Object { $_ -notmatch $skip })
}

$files = if ($Paths) { @($Paths) } else { Get-TrackedScripts $repoRoot }
if (-not $files.Count) { Write-Output 'scripts: no script found to read'; exit 1 }

$utf8 = New-Object System.Text.UTF8Encoding($false)
$ansi = [System.Text.Encoding]::Default
$hits = New-Object System.Collections.ArrayList
$named = @{}
function Hit([string] $rel, [int] $n, [string] $what) {
    [void] $hits.Add(('  {0}:{1}: {2}' -f $rel.Replace('\', '/'), $n, $what))
    $script:named[$rel] = $true
}

foreach ($rel in $files) {
    $full = Join-Path $repoRoot $rel
    if (-not (Test-Path -LiteralPath $full)) { Hit $rel 0 'missing'; continue }
    $bytes = [IO.File]::ReadAllBytes($full)
    $bom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF

    # As 5.1 reads it: UTF-8 with the mark, the system codepage without one.
    if ($bom) { $text = $utf8.GetString($bytes, 3, $bytes.Length - 3) } else { $text = $ansi.GetString($bytes) }
    if (-not $bom) {
        $line = 1
        for ($i = 0; $i -lt $bytes.Length; $i++) {
            if ($bytes[$i] -eq 0x0A) { $line++ }
            elseif ($bytes[$i] -gt 0x7F) { Hit $rel $line 'encoding: a character outside ASCII, and no UTF-8 byte order mark'; break }
        }
    }

    $tokens = $null; $errors = $null
    [void] [System.Management.Automation.Language.Parser]::ParseInput($text, $full, [ref] $tokens, [ref] $errors)
    foreach ($e in @($errors)) { Hit $rel $e.Extent.StartLineNumber ('parse: ' + $e.Message) }

    $first = @($tokens | Where-Object { $_.Kind -ne 'NewLine' -and $_.Kind -ne 'EndOfInput' }) | Select-Object -First 1
    if (-not $first) { Hit $rel 1 'help: the file is empty, no help block' }
    elseif ($first.Kind -ne 'Comment' -or -not $first.Text.StartsWith('<#')) {
        $what = if ($first.Kind -eq 'Comment') { 'help: opens on # lines, not on a help block (a block comment holding .SYNOPSIS)' } else { 'help: opens on code, not on a help block (a block comment holding .SYNOPSIS)' }
        Hit $rel $first.Extent.StartLineNumber $what
    }
    elseif ($first.Text -notmatch '(?m)^\s*\.SYNOPSIS\b') { Hit $rel $first.Extent.StartLineNumber 'help: its first block has no .SYNOPSIS' }
}

if ($hits.Count) {
    $hits | ForEach-Object { Write-Output $_ }
    Write-Output ('scripts: {0} finding(s) in {1} of {2} scripts' -f $hits.Count, $named.Count, $files.Count)
    exit 1
}
Write-Output ('scripts: {0} scripts read as written, each on its help block' -f $files.Count)
exit 0
