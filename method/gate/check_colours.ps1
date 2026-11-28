<#
.SYNOPSIS
    The colours come from the tokens: no colour literal (#..., rgb(...), rgba(...), hsl(...), hsla(...)) in a page of page/
    outside the tokens block of the shared stylesheet.

.DESCRIPTION
    So the page keeps the design's colours. Reads every .css, .html, .js and .svg under page/. The tokens block of a file is the stylesheet's head as
    page/lorisse.css writes it: from its first `:root {` line to the closing `}` of its `:root[data-theme="light"] {`
    rule; inside it a literal is allowed on a custom property's line (`--cb-...: #...;`) only. Anywhere else a literal is
    a finding, each printed with its file, line and text.

    The extension's copies of the page (its media/) live in the extension's own repository, whose check holds them
    to the same rule.

.PARAMETER Root
    The repository to read. Default: the one this script sits in (two levels up).

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/check_colours.ps1

.NOTES
    Windows PowerShell 5.1 compatible. Reads only. Exit 0 when page/ holds no literal outside the tokens, else 1.
#>
[CmdletBinding()]
param([string] $Root)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
$kinds = @('.css', '.html', '.js', '.svg')
# A hex colour not part of an entity (&#123;) or a word; rgb( rgba( hsl( hsla( as a call.
$literal = New-Object System.Text.RegularExpressions.Regex ('(?<![&\w#])#(?:[0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3,4})(?![\w-])|(?<![\w-])(?:rgba?|hsla?)\s*\(', 'IgnoreCase')

# The findings of one file: "path:line: text" for each line with a literal outside the tokens block.
function Find-Literals([string] $full, [string] $rel) {
    $lines = [IO.File]::ReadAllLines($full)
    $start = -1; $end = -1; $light = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($start -lt 0 -and $lines[$i] -match '^\s*:root\s*\{') { $start = $i }
        if ($start -ge 0 -and $light -lt 0 -and $lines[$i] -match '^\s*:root\[data-theme="light"\]\s*\{') { $light = $i }
        if ($light -ge 0 -and $i -gt $light -and $lines[$i] -match '^\s*\}\s*$') { $end = $i; break }
    }
    $out = @()
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        if (-not $literal.IsMatch($l)) { continue }
        $inBlock = $start -ge 0 -and $end -ge 0 -and $i -ge $start -and $i -le $end
        if ($inBlock -and $l -match '^\s*--[\w-]+\s*:') { continue }
        $out += ('  {0}:{1}: {2}' -f $rel, ($i + 1), $l.Trim())
    }
    return $out
}
function Get-Files([string] $dir) {
    $full = Join-Path $repoRoot $dir
    if (-not (Test-Path -LiteralPath $full)) { return @() }
    return @(Get-ChildItem -LiteralPath $full -Recurse -File | Where-Object { $kinds -contains $_.Extension.ToLowerInvariant() } | Sort-Object FullName)
}
function Rel([IO.FileInfo] $f) { return ($f.FullName.Substring($repoRoot.Length).TrimStart('\', '/') -replace '\\', '/') }

$pageHits = @(); $pageRead = 0
foreach ($f in (Get-Files 'page')) { $pageRead++; $pageHits += @(Find-Literals $f.FullName (Rel $f)) }

if ($pageHits.Count) {
    Write-Host ('colours: page/: {0} colour literal(s) outside the tokens:' -f $pageHits.Count)
    $pageHits | ForEach-Object { Write-Host $_ }
    exit 1
}
Write-Host ('colours: page/: {0} files read, no colour literal outside the tokens' -f $pageRead)
exit 0
