<#
.SYNOPSIS
    The two halves apart, two readings: red when a script or a page of the method's half (method/, start/, page/,
    practices/) loads, runs or needs a file of a tool's half (claude-code/), and red when a file of the method's half
    names a tool. First its cases over made-up files under target/halves-test/, then the two readings over the
    repository.

.DESCRIPTION
    The first reading, what the method's half needs. A script of the method's half (.ps1, .psm1, .psd1), its help
    block and its comment lines left out, is read line by line:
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

    The second reading, what the method's half names (method/CONTRACT.md C-5.7). Every tracked file under method/,
    start/, page/ and practices/, the root README.md and status.yaml, is read line by line: a line holding one of
    the words of $toolWords, in any case, is a finding, named with its file, its line and the word. A word starts
    where no letter stands before it; the two words of a host's add-on end where no letter follows them, so a
    file's extension (".ps1", "the extensions it reads") is no finding. Left out, each with its reason
    ($nameLeftOut): a review line; a line that points a reader at the tool's half by its path, or names a tool's dot
    folder (a dot, then one of the words); the root README's sentence naming its author and its sentence naming
    today's tool; the check's own list of words; the LICENSE; one line of a page the owner has read
    (method/README.md, the tool's own file a project gets).

    The cases end on `halves: ALL GREEN (<n> cases)`; the check then prints each finding,
    `halves: <file>:<line>: <the line>` for a need, `halves: <file>:<line>: names a tool (<word>): <the line>` for a
    name, and ends on `halves: <n> files of the method's half read, none names a tool (left out: ...)`, after the
    first reading's `halves: <n> files of the method's half read, none needs a file of a tool's half (allowed: ...)`,
    or on `halves: <n> finding(s): ...`.

.PARAMETER Root
    The repository to read. Default: the one this script sits in (two levels up).

.PARAMETER Half
    The folder of a tool's half, at the repository's root. Default: claude-code.

.NOTES
    Windows PowerShell 5.1. Writes under target/halves-test/ only. Exit 0 when the cases pass and nothing is found,
    1 otherwise. The source stays ASCII.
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

# -- the second reading's words and what it leaves out --------------------------------------------------------------
# The words that name a tool, any case: the check's own list, its one line left out of the reading.
$toolWords = @('Claude', 'Anthropic', 'VS Code', 'vscode', 'Visual Studio', 'the extension', 'extension''s', 'lorisse')
# A word starts where no letter stands before it; the add-on's two words end where no letter follows; a space is any space.
$wordRe = New-Object System.Text.RegularExpressions.Regex ('(?<![a-z])(' + ((@($toolWords | ForEach-Object {
    $w = [regex]::Escape($_) -replace '\\ ', '\s+'
    if ($_ -match 'extension') { $w + '(?![a-z])' } else { $w }
})) -join '|') + ')'), 'IgnoreCase'
# A tool's dot folder: a dot, then one of the words written as one token.
$dotRe = '(?i)(^|[^\w.])\.(' + ((@($toolWords | Where-Object { $_ -match '^[A-Za-z]+$' } | ForEach-Object { [regex]::Escape($_) })) -join '|') + ')[\w-]*'
# The tool's half by its path: its folder's name standing alone, with or without a slash after it.
$halfPathRe = '(^|[^\w-])' + [regex]::Escape($Half) + '(?![\w-])'
# The lines left out, each its file (any file when empty; a whole file when match is empty), the words it carries, and why.
$nameLeftOut = @(
    [pscustomobject] @{ file = ''; match = '^>\s*(written|generated) by '; why = 'a review line' }
    [pscustomobject] @{ file = ''; match = $halfPathRe; why = 'a line pointing at the tool''s half by its path' }
    [pscustomobject] @{ file = ''; match = $dotRe; why = 'a line naming a tool''s dot folder' }
    [pscustomobject] @{ file = 'README.md'; match = '^This repository was written by '; why = 'the root README''s sentence naming its author' }
    [pscustomobject] @{ file = 'README.md'; match = 'Today that tool is '; why = 'the root README''s sentence naming today''s tool' }
    [pscustomobject] @{ file = 'method\gate\check_halves.ps1'; match = '^\s*\$toolWords\s*='; why = 'the check''s own list of words' }
    [pscustomobject] @{ file = 'LICENSE'; match = ''; why = 'the LICENSE' }
    [pscustomobject] @{ file = 'method\README.md'; match = '^- `[A-Z]+\.md`, pointing at `AGENTS\.md`;$'; why = 'the line of method/README.md, a page the owner has read, on the tool''s own file a project gets' }
)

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

# Every line of the method's half that names a tool, under a top folder, for the files named: its file, line and word.
function Find-Names([string] $Top, [string[]] $Rels) {
    $found = New-Object System.Collections.ArrayList
    foreach ($rel in $Rels) {
        $r = $rel.Replace('/', '\')
        $first = ($r -split '\\')[0]
        if (($pure -notcontains $first -or $r -notmatch '\\') -and @('README.md', 'status.yaml') -notcontains $r) { continue }
        $path = Join-Path $Top $r
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        $text = [IO.File]::ReadAllText($path, $utf8)
        if ($text.IndexOf([char] 0) -ge 0) { continue }
        $lines = $text -split "\r?\n"
        $whole = @($nameLeftOut | Where-Object { $_.file -and $_.file -ieq $r -and -not $_.match })
        if ($whole.Count) { continue }
        $rules = @($nameLeftOut | Where-Object { $_.match -and (-not $_.file -or $_.file -ieq $r) })
        for ($i = 0; $i -lt $lines.Count; $i++) {
            $l = $lines[$i]
            $m = $wordRe.Match($l)
            if (-not $m.Success) { continue }
            $out = @($rules | Where-Object { $l -match $_.match })
            if ($out.Count) { continue }
            [void] $found.Add([pscustomobject] @{ file = $r.Replace('\', '/'); n = $i + 1; word = $m.Value; text = $l.Trim() })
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
# A case's text: <half> the tool's folder; <wK>, <uK>, <lK> the K-th word of $toolWords as it is, in capitals, in small letters.
function Expand-Case([string] $t) {
    $t = $t.Replace('<half>', $Half)
    for ($k = 0; $k -lt $toolWords.Count; $k++) {
        $t = $t.Replace(('<w{0}>' -f $k), $toolWords[$k]).Replace(('<u{0}>' -f $k), $toolWords[$k].ToUpperInvariant()).Replace(('<l{0}>' -f $k), $toolWords[$k].ToLowerInvariant())
    }
    return $t
}
# A case: its files (a path, then its text), the reading (needs or names), the findings it must give.
function Write-CaseFiles([string] $folder, [hashtable] $files) {
    $top = Join-Path $base $folder
    foreach ($k in $files.Keys) {
        $p = Join-Path $top $k
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $p) | Out-Null
        [IO.File]::WriteAllText($p, (Expand-Case $files[$k]), $utf8)
    }
    return $top
}
function Try-Case([string] $name, [string] $folder, [hashtable] $files, [int] $want) {
    $top = Write-CaseFiles $folder $files
    $got = @(Find-Needs $top @($files.Keys))
    Case ('{0} ({1} finding(s), {2} wanted)' -f $name, $got.Count, $want) ($got.Count -eq $want)
}
function Try-Names([string] $name, [string] $folder, [hashtable] $files, [int] $want) {
    $top = Write-CaseFiles $folder $files
    $got = @(Find-Names $top @($files.Keys))
    $script:lastGot = $got
    Case ('{0} ({1} finding(s), {2} wanted)' -f $name, $got.Count, $want) ($got.Count -eq $want)
}
$help = "<#`n.SYNOPSIS`n    a case`n#>`n"
# The first reading: what the method's half needs.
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

# The second reading: what the method's half names.
Try-Names 'a page naming a tool in words: red' 'n1' @{ 'practices\a.md' = "# a page`n`nOpen it in <w2> and read on.`n" } 1
$n1 = @($script:lastGot)
Case 'a finding names the file, the line and the word' ($n1.Count -eq 1 -and $n1[0].file -eq 'practices/a.md' -and $n1[0].n -eq 3 -and $n1[0].word -eq $toolWords[2])
Try-Names 'a script''s comment naming a host''s add-on: red' 'n2' @{ 'page\b.ps1' = ($help + "# shown in <w5>'s tab`n`$x = 1`n") } 1
$every = (@(0..($toolWords.Count - 1) | ForEach-Object { 'a line with <u{0}> in it, and one with <l{0}>' -f $_ }) -join "`n") + "`n"
Try-Names 'every word, in capitals and in small letters: one finding a line' 'n3' @{ 'start\b.md' = $every } $toolWords.Count
Try-Names 'a name inside a longer word (a host object named after an agent): red' 'n4' @{ 'page\i.html' = "<script>const h = window.<l7>Host;</script>`n" } 1
Try-Names 'a file''s extension (.ps1) and the extensions a page lists: left alone' 'n5' @{ 'page\c.md' = "# a page`n`nA file's extension (.ps1) is read; the extensions .md and .yaml too; an extension is a suffix.`n" } 0
Try-Names 'a review line naming its writer: left alone' 'n6' @{ 'method\d.md' = "# a page`n`n> written by <w7> 2026-11-04 - reviewed by the owner: not yet`n" } 0
Try-Names 'a line pointing at the tool''s half by its path, a row of the table by its path, a tool''s dot folder: left alone' 'n7' @{
    'start\e.md'  = "<w0> adds its guard (``<half>/hooks/``).`nIts settings sit in ``.<l0>/settings.json``.`n"
    'status.yaml' = "parts:`n  tool: { what: `"<w0>'s half`", path: <half> }`n"
} 0
Try-Names 'the root README''s sentence naming its author and its sentence naming today''s tool: left alone' 'n8' @{ 'README.md' = "# x`n`nThis repository was written by <w7>, an agent.`n`nTwo halves. Today that tool is <w0> Code.`n" } 0
Try-Names 'the same two sentences in another page: red' 'n9' @{ 'practices\f.md' = "# x`n`nThis repository was written by <w7>, an agent.`n`nTwo halves. Today that tool is <w0> Code.`n" } 2
Try-Names 'a row of the table naming a tool, no path on its line: red' 'n10' @{ 'status.yaml' = "parts:`n  counter: { what: `"<w1>'s counter`", path: tokens }`n" } 1
Try-Names 'a file of the tool''s half, or outside both halves: left alone' 'n11' @{ ($Half + '\g.md') = "<w0> and <w2>`n"; 'other\h.md' = "<w0>`n" } 0
Try-Names 'the check''s own list of words: left alone in the check, red in another file' 'n12' @{
    'method\gate\check_halves.ps1' = ($help + "`$toolWords = @('<w0>', '<w7>')`n")
    'method\gate\other.ps1'        = ($help + "`$toolWords = @('<w0>', '<w7>')`n")
} 1
Try-Names 'the LICENSE: left alone' 'n13' @{ 'LICENSE' = "Copyright <w7>`n" } 0
Try-Names 'the one line of a page the owner has read: left alone there, red elsewhere' 'n14' @{
    'method\README.md' = "# x`n`n- ``<u0>.md``, pointing at ``AGENTS.md``;`n"
    'start\README.md'  = "# x`n`n- ``<u0>.md``, pointing at ``AGENTS.md``;`n"
} 1

if ($script:failed.Count) {
    Write-Output ('halves: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
Write-Output ('halves: ALL GREEN ({0} cases)' -f $script:cases)

# -- the two readings over the repository ----------------------------------------------------------------------------
$all = @(Get-PageFiles $repoRoot)
$files = @($all | Where-Object { $pure -contains (($_ -split '\\')[0]) })
$findings = @(Find-Needs $repoRoot $files)
foreach ($f in $findings) { Write-Output ('halves: {0}:{1}: {2}' -f $f.file, $f.n, $f.text) }
$nameFiles = @($all | Where-Object { ($pure -contains (($_ -split '\\')[0]) -and $_ -match '\\') -or @('README.md', 'status.yaml') -contains $_ })
$names = @(Find-Names $repoRoot $nameFiles)
foreach ($f in $names) { Write-Output ('halves: {0}:{1}: names a tool ({2}): {3}' -f $f.file, $f.n, $f.word, $f.text) }
$allowedLine = (@($allowed | ForEach-Object { '{0}, {1}' -f $_.file.Replace('\', '/'), $_.why }) -join '; ')
$leftOutLine = (@($nameLeftOut | ForEach-Object { $_.why }) -join '; ')
if ($findings.Count -or $names.Count) {
    Write-Output ('halves: {0} finding(s): {1} where the method''s half needs a file of {2}/ (allowed: {3}); {4} where it names a tool (left out: {5})' -f ($findings.Count + $names.Count), $findings.Count, $Half, $allowedLine, $names.Count, $leftOutLine)
    exit 1
}
Write-Output ('halves: {0} files of the method''s half read, none needs a file of a tool''s half (allowed: {1})' -f $files.Count, $allowedLine)
Write-Output ('halves: {0} files of the method''s half read, none names a tool (left out: {1})' -f $nameFiles.Count, $leftOutLine)
exit 0
