<#
.SYNOPSIS
    The two halves apart: red when a script or a page of the method's half (method/, start/, page/, practices/)
    loads, runs or needs a file of a tool's half (claude-code/). First its cases over made-up files under
    target/halves-test/, then the check over the repository.

.DESCRIPTION
    A script of the method's half (.ps1, .psm1, .psd1), its help block and its comment lines left out, is read line
    by line:
      - a line that names a path into the tool's half and loads or runs it (dot-sourced, called with &, -File,
        -Script, Start-Process, Import-Module, Invoke-Expression) or reads it (Get-Content, ReadAll..., Test-Path,
        Copy-Item) is a finding;
      - a variable given a path into the tool's half (or a path built from such a variable, never what a call
        printed) is followed: each later line that uses it is a finding, the file needing what it names.
    A page of the method's half (.md, .json, .yaml, .yml, .html, .txt) is a finding on a line that runs a script of
    the tool's half (-File, or dot-sourced). A page may still point a reader at the tool's half in words; a comment
    may name it; a made-up file may be written under a folder of that name.
    Two places are allowed, each by its file and the line's words:
      - method/gate/verify.ps1, the gate's reading of the list of a tool's checks (claude-code/gate/steps.ps1);
      - page/project_view.ps1, the page's token counter (claude-code/tokens/), run first when it stands beside it.
    The cases end on `halves: ALL GREEN (<n> cases)`; the check then prints each finding,
    `halves: <file>:<line>: <the line>`, and its last line `halves: <n> files of the method's half read, none needs
    a file of a tool's half` or `halves: <n> finding(s)`.

.PARAMETER Root
    The repository to read. Default: the one this script sits in (two levels up).

.PARAMETER Half
    The folder of a tool's half, at the repository's root. Default: claude-code.

.NOTES
    Windows PowerShell 5.1. Writes under target/halves-test/ only. Exit 0 when the cases pass and nothing is found,
    1 otherwise.
#>
[CmdletBinding()]
param(
    [string] $Root,
    [string] $Half = 'claude-code'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
. (Join-Path $PSScriptRoot 'pages_lib.ps1')
$utf8 = New-Object System.Text.UTF8Encoding($false)

# The method's half: the folders whose scripts and pages work with any agent.
$pure = @('method', 'start', 'page', 'practices')
$scriptKinds = @('.ps1', '.psm1', '.psd1')
$pageKinds = @('.md', '.json', '.yaml', '.yml', '.html', '.txt')
# The two places allowed, each its file and the words its line carries.
$allowed = @(
    [pscustomobject] @{ file = 'method\gate\verify.ps1'; match = 'gate[\\/]steps\.ps1|\$toolList\b'; why = 'the gate''s list of a tool''s checks' }
    [pscustomobject] @{ file = 'page\project_view.ps1'; match = 'tokens|\$counter\b'; why = 'the page''s token counter' }
)
$halfRe = '(^|[^\w-])' + [regex]::Escape($Half) + '[\\/]'
# Loading, running or reading a file, on one line.
$verbRe = '(^|[\s(;{])\.\s+[(''"$]|(^|[\s(;{=])&\s*[(''"$\w]|-File\b|-Script\b|\bStart-Process\b|\bImport-Module\b|\bInvoke-Expression\b|\biex\b|\bGet-Content\b|\bReadAll(Text|Lines|Bytes)\b|\bCopy-Item\b|\bTest-Path\b'
# A page that runs a script of the tool's half: `-File <path>` or a dot-sourced one, a placeholder allowed in the path.
$pageRe = '(-File\s+|(^|\s)\.\s+)["`'']?(?:<[^>]*>|[^\s"`''])*?' + [regex]::Escape($Half) + '[\\/]'

# Every line of the method's half that needs a file of the tool's half, under a top folder, for the files named.
function Find-Needs([string] $Top, [string[]] $Rels) {
    $found = New-Object System.Collections.ArrayList
    foreach ($rel in $Rels) {
        $r = $rel.Replace('/', '\')
        $first = ($r -split '\\')[0]
        if ($pure -notcontains $first) { continue }
        $ext = [IO.Path]::GetExtension($r).ToLowerInvariant()
        $path = Join-Path $Top $r
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        $lines = [IO.File]::ReadAllLines($path)
        if ($scriptKinds -contains $ext) {
            $inBlock = $false
            $vars = @{}
            for ($i = 0; $i -lt $lines.Count; $i++) {
                $l = $lines[$i]
                $t = $l.Trim()
                if ($inBlock) { if ($t -match '#>') { $inBlock = $false }; continue }
                if ($t.StartsWith('<#')) { if ($t -notmatch '#>') { $inBlock = $true }; continue }
                if ($t.StartsWith('#') -or -not $t) { continue }
                $usesVar = $false
                foreach ($v in @($vars.Keys)) { if ($l -match ('\$' + [regex]::Escape($v) + '\b')) { $usesVar = $true } }
                $assign = [regex]::Match($l, '^\s*\$(\w+)\s*=(?!=)\s*(.*)$')
                # a variable given a path is followed; one given what a call of that path printed is the call's line
                if ($assign.Success -and (($assign.Groups[2].Value -match $halfRe) -or $usesVar) -and ($assign.Groups[2].Value -notmatch $verbRe)) { $vars[$assign.Groups[1].Value] = $true; continue }
                $need = $usesVar -or (($l -match $halfRe) -and ($l -match $verbRe))
                if (-not $need) { continue }
                $ok = @($allowed | Where-Object { $_.file -ieq $r -and $l -match $_.match })
                if ($ok.Count) { continue }
                [void] $found.Add([pscustomobject] @{ file = $r.Replace('\', '/'); n = $i + 1; text = $t })
            }
        }
        elseif ($pageKinds -contains $ext) {
            for ($i = 0; $i -lt $lines.Count; $i++) {
                if ($lines[$i] -match $pageRe) { [void] $found.Add([pscustomobject] @{ file = $r.Replace('\', '/'); n = $i + 1; text = $lines[$i].Trim() }) }
            }
        }
    }
    return $found
}

# -- the cases: each a made-up folder under target/halves-test/, its files written, the findings counted -----------
$base = Join-Path $repoRoot 'target\halves-test'
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
New-Item -ItemType Directory -Force -Path $base | Out-Null
$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok) {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: ' + $name) }
}
# A case: its files (a path, then its text with <half> standing for the tool's folder), the findings it must give.
function Try-Case([string] $name, [string] $folder, [hashtable] $files, [int] $want) {
    $top = Join-Path $base $folder
    foreach ($k in $files.Keys) {
        $p = Join-Path $top $k
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $p) | Out-Null
        [IO.File]::WriteAllText($p, $files[$k].Replace('<half>', $Half), $utf8)
    }
    $got = @(Find-Needs $top @($files.Keys))
    Case ('{0} ({1} finding(s), {2} wanted)' -f $name, $got.Count, $want) ($got.Count -eq $want)
}
$help = "<#`n.SYNOPSIS`n    a case`n#>`n"
Try-Case 'a script of the method''s half dot-sourcing a file of the tool''s half: red' 'c1' @{ 'method\a.ps1' = ($help + ". (Join-Path `$PSScriptRoot '..\<half>\hooks\x.ps1')`n") } 1
Try-Case 'a script keeping a path of the tool''s half and copying that file: red' 'c2' @{ 'start\b.ps1' = ($help + "`$guard = Join-Path `$repo '<half>\hooks\guard.ps1'`nCopy-Item -LiteralPath `$guard -Destination `$dest`n") } 1
Try-Case 'a script running a script of the tool''s half: red' 'c3' @{ 'page\c.ps1' = ($help + "& powershell -NoProfile -File (Join-Path `$root '<half>/tokens/usage.ps1')`n") } 1
Try-Case 'a page whose step runs a script of the tool''s half: red' 'c4' @{ 'practices\d.md' = "# a page`n`n1. In the terminal, run ``powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/<half>/install/x.ps1``.`n" } 1
Try-Case 'the page''s counter copied into another file: red' 'c5' @{ 'page\other.ps1' = ($help + "`$counter = Join-Path `$root '<half>\tokens'`n& powershell -File (Join-Path `$counter 'usage.ps1')`n") } 1
Try-Case 'a page pointing at the tool''s half in words: left alone' 'c6' @{ 'practices\e.md' = "# a page`n`nThe skill (``<half>/skills/feedback/``) reads the notes; see ``<half>/README.md``.`n" } 0
Try-Case 'a comment naming the tool''s half: left alone' 'c7' @{ 'method\f.ps1' = ($help + "# the guard sits in <half>/hooks/, beside method/`n`$x = 1`n") } 0
Try-Case 'a made-up file written under a folder named as the tool''s half: left alone' 'c8' @{ 'page\g.ps1' = ($help + "Put (Join-Path `$base 'x/<half>/tokens/usage.ps1') @('exit 1')`n") } 0
Try-Case 'the tool''s half loading the method''s: left alone' 'c9' @{ ($Half + '\h.ps1') = ($help + ". (Join-Path `$PSScriptRoot '..\method\x.ps1')`n") } 0
Try-Case 'the two places allowed: the gate''s list of a tool''s checks, the page''s token counter: left alone' 'c10' @{
    'method\gate\verify.ps1' = ($help + "`$toolList = Join-Path `$repoRoot '<half>\gate\steps.ps1'`nif (Test-Path -LiteralPath `$toolList -PathType Leaf) { . `$toolList }`n")
    'page\project_view.ps1'  = ($help + "`$counter = Join-Path (Split-Path -Parent `$PSScriptRoot) '<half>\tokens'`n& powershell -File (Join-Path `$counter 'usage.ps1')`n")
} 0

if ($script:failed.Count) {
    Write-Output ('halves: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
Write-Output ('halves: ALL GREEN ({0} cases)' -f $script:cases)

# -- the check over the repository ---------------------------------------------------------------------------------
$files = @(Get-PageFiles $repoRoot | Where-Object { $pure -contains (($_ -split '\\')[0]) })
$findings = @(Find-Needs $repoRoot $files)
foreach ($f in $findings) { Write-Output ('halves: {0}:{1}: {2}' -f $f.file, $f.n, $f.text) }
if ($findings.Count) {
    Write-Output ('halves: {0} finding(s): the method''s half needs a file of {1}/ (allowed: {2})' -f $findings.Count, $Half, (@($allowed | ForEach-Object { '{0}, {1}' -f $_.file.Replace('\', '/'), $_.why }) -join '; '))
    exit 1
}
Write-Output ('halves: {0} files of the method''s half read, none needs a file of a tool''s half (allowed: {1})' -f $files.Count, (@($allowed | ForEach-Object { '{0}, {1}' -f $_.file.Replace('\', '/'), $_.why }) -join '; '))
exit 0
