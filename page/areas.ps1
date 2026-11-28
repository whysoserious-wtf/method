<#
.SYNOPSIS
    areas.ps1 - the kinds the tree is made of, read off the project, dot-sourced by project_view.ps1. A project names
    its own kinds, so that its files do not all fall in `other`. Not run alone.

.DESCRIPTION
    An area is a name and its globs. The project names its own under a key `areas:` of its road file (`road.yaml`, else
    `docs/road.yaml`: the file that already carries the page's `now:`), one line an area, in the order they are tried:

      areas:
        - { name: rust, globs: ["crates/**", "*.rs", "Cargo.*"] }
        - { name: front, globs: ["app/**", "*.ts"] }

    A file falls in the first area one of whose globs matches it, else in `other` (always there, always last). A glob
    with a `/` is matched from the repository's root, one without against the file's name wherever it sits; `*` is any
    run of characters but `/`, `**` any run with `/`, `**/` zero or more folders. No key: the default list below.

    Left out of every count (the tree, its weeks, a part's lines): what git ignores (the file list is `git ls-files`),
    the worktrees, the build folders and the lock files of $excludeGlobs; a file of $dataExtensions counts no line.
    Counted apart, never in a kind (project_view.ps1): the paths of the table's rows with no stage and edits on ask
    (code not the project's own: a vendor's, a generator's, another person's drop), and what the road file hides.
#>

$defaultAreas = @(
    [pscustomobject]@{ name = 'rust';    globs = @('crates/**', 'src/**/*.rs', '*.rs', 'Cargo.*') }
    # C has its own kind, or a firmware's files would fall in other (the globs ignore case: `*.s` is `.S` too)
    [pscustomobject]@{ name = 'c';       globs = @('*.c', '*.h', '*.cpp', '*.hpp', '*.cc', '*.hh', '*.cxx', '*.s', '*.ld') }
    [pscustomobject]@{ name = 'front';   globs = @('app/**', '*.ts', '*.tsx', '*.js', '*.jsx', '*.mjs', '*.css', '*.html') }
    [pscustomobject]@{ name = 'docs';    globs = @('*.md') }
    [pscustomobject]@{ name = 'yaml';    globs = @('*.yaml', '*.yml', '*.toml', '*.json') }
    [pscustomobject]@{ name = 'scripts'; globs = @('*.ps1', '*.psd1', '*.psm1', '*.sh', '*.py', '*.bat', '*.cmd') }
)
# Files whose lines mean nothing (pictures, recordings, archives, office files, fonts, binaries, data dumps): never
# counted, whatever their kind. An extension, lower case, with its dot.
$dataExtensions = @('.png', '.jpg', '.jpeg', '.gif', '.bmp', '.ico', '.icns', '.svg', '.webp', '.tif', '.tiff', '.psd',
    '.wav', '.mp3', '.ogg', '.flac', '.mp4', '.mov', '.avi', '.mkv', '.webm',
    '.zip', '.7z', '.gz', '.tgz', '.tar', '.xz', '.bz2', '.rar',
    '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.odt',
    '.woff', '.woff2', '.ttf', '.otf', '.eot',
    '.exe', '.dll', '.so', '.dylib', '.a', '.lib', '.o', '.obj', '.elf', '.bin', '.hex', '.dat', '.lock',
    '.csv', '.tsv', '.jsonl', '.ndjson', '.log', '.pcap', '.pcapng', '.ulg', '.bag', '.mcap', '.db', '.sqlite', '.parquet', '.npy', '.npz')
$excludeGlobs = @('**/.worktrees/**', '.claude/worktrees/**', '**/target/**', '**/node_modules/**', '**/dist/**',
    '*.lock', '*-lock.json', '*-lock.yaml', 'npm-shrinkwrap.json')
# Names the page's data already uses for another key of a week or of the tree.
$reservedAreas = @('other', 'total', 'delta', 'commits', 'week', 'other_top')

# A glob as {regex, anchored}: anchored when it holds a `/` (matched on the whole path), else matched on the name.
function GlobRegex([string] $g) {
    $g = $g.Trim() -replace '\\', '/'
    $sb = New-Object System.Text.StringBuilder
    $i = 0
    while ($i -lt $g.Length) {
        $c = $g[$i]
        if ($c -eq '*') {
            if ($i + 1 -lt $g.Length -and $g[$i + 1] -eq '*') {
                if ($i + 2 -lt $g.Length -and $g[$i + 2] -eq '/') { [void] $sb.Append('(?:.*/)?'); $i += 3; continue }
                [void] $sb.Append('.*'); $i += 2; continue
            }
            [void] $sb.Append('[^/]*'); $i++; continue
        }
        if ($c -eq '?') { [void] $sb.Append('[^/]'); $i++; continue }
        [void] $sb.Append([regex]::Escape([string] $c)); $i++
    }
    $rx = New-Object System.Text.RegularExpressions.Regex (('^' + $sb.ToString() + '$'), 'IgnoreCase')
    return [pscustomobject]@{ glob = $g; regex = $rx; anchored = $g.Contains('/') }
}
function GlobMatch($compiled, [string] $path) {
    $p = $path -replace '\\', '/'
    if ($compiled.anchored) { return $compiled.regex.IsMatch($p) }
    return $compiled.regex.IsMatch(($p -split '/')[-1])
}

# The project's areas: {from, list[{name, globs}], warnings[]}; `from` is the file read, or "the default".
function ReadAreas([string] $root) {
    $warnings = @()
    foreach ($rel in @('road.yaml', 'docs/road.yaml')) {
        $f = Join-Path $root $rel
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { continue }
        $in = $false; $found = $false; $list = @(); $seen = @{}
        foreach ($l in (Get-Content -LiteralPath $f -Encoding UTF8)) {
            if ($l -match '^\s*#' -or -not $l.Trim()) { continue }
            if ($l -match '^([\w-]+):') { $in = ($Matches[1] -eq 'areas'); if ($in) { $found = $true }; continue }
            if (-not $in) { continue }
            if ($l -notmatch '^\s*-\s*\{(.*)\}\s*(#.*)?$') { $warnings += ('{0}: an areas line not read: {1}' -f $rel, $l.Trim()); continue }
            $b = $Matches[1]
            $n = ''
            if ($b -match '(?<![\w-])name:\s*"?([^",}\s]+)"?') { $n = $Matches[1].ToLowerInvariant() }
            $gl = @()
            if ($b -match '(?<![\w-])globs:\s*\[([^\]]*)\]') { $gl = @($Matches[1] -split ',' | ForEach-Object { $_.Trim().Trim('"').Trim("'") } | Where-Object { $_ }) }
            if ($n -notmatch '^[a-z][a-z0-9_-]*$') { $warnings += ('{0}: an area without a plain name, left out: {1}' -f $rel, $l.Trim()); continue }
            if ($n -eq 'other') { continue }
            if ($reservedAreas -contains $n -or $seen.ContainsKey($n)) { $warnings += ('{0}: the area name "{1}" is taken, left out' -f $rel, $n); continue }
            if (-not $gl.Count) { $warnings += ('{0}: the area "{1}" has no glob, left out' -f $rel, $n); continue }
            $seen[$n] = $true
            $list += [pscustomobject]@{ name = $n; globs = $gl }
        }
        if ($found) { return [pscustomobject]@{ from = $rel; list = $list; warnings = $warnings } }
    }
    return [pscustomobject]@{ from = 'the default'; list = $defaultAreas; warnings = $warnings }
}

# What the project asks the page not to draw, so that a type of file can be left out of the picture: two
# keys of the same road file as `areas:`, each an inline list, read from the first road file that holds either.
#
#   page_hide_kinds: [other, docs]
#   page_hide_paths: ["docs/", "fixtures/"]
#
# {from, kinds[], paths[], warnings[]}: a kind by its name, a path as a folder or a file from the root ("docs/" and
# "docs" alike); a key not written as `[...]` is a warning and hides nothing.
function ReadHide([string] $root) {
    foreach ($rel in @('road.yaml', 'docs/road.yaml')) {
        $f = Join-Path $root $rel
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { continue }
        $found = $false; $kinds = @(); $paths = @(); $warnings = @()
        foreach ($l in (Get-Content -LiteralPath $f -Encoding UTF8)) {
            if ($l -notmatch '^(page_hide_kinds|page_hide_paths):\s*(.*?)\s*(#.*)?$') { continue }
            $found = $true; $key = $Matches[1]; $v = $Matches[2]
            if ($v -notmatch '^\[(.*)\]$') { $warnings += ('{0}: {1} is not a list in brackets, nothing hidden by it' -f $rel, $key); continue }
            $items = @($Matches[1] -split ',' | ForEach-Object { $_.Trim().Trim('"').Trim("'").Trim() } | Where-Object { $_ })
            if ($key -eq 'page_hide_kinds') { $kinds += @($items | ForEach-Object { $_.ToLowerInvariant() }) }
            else { $paths += @($items | ForEach-Object { ($_ -replace '\\', '/' -replace '^\./', '').TrimStart('/').TrimEnd('/') } | Where-Object { $_ }) }
        }
        if ($found) { return [pscustomobject]@{ from = $rel; kinds = $kinds; paths = $paths; warnings = $warnings } }
    }
    return [pscustomobject]@{ from = ''; kinds = @(); paths = @(); warnings = @() }
}
# The path of a list a file falls under ("Drivers" holds "Drivers/x.c" and "Drivers"), else $null.
function UnderOne([string] $path, $list) {
    $p = $path -replace '\\', '/'
    foreach ($x in $list) { if ($p -eq $x -or $p.StartsWith($x + '/')) { return $x } }
    return $null
}

# The areas ready to match: [{name, globs[compiled]}], in their order.
function CompileAreas($list) {
    return @($list | ForEach-Object { [pscustomobject]@{ name = $_.name; globs = @($_.globs | ForEach-Object { GlobRegex $_ }) } })
}
$script:excludeCompiled = @($excludeGlobs | ForEach-Object { GlobRegex $_ })

# A tracked path counts unless a glob of $excludeGlobs matches it.
function IsCounted([string] $path) {
    foreach ($c in $script:excludeCompiled) { if (GlobMatch $c $path) { return $false } }
    return $true
}
# A path's extension, lower case with its dot ("" without one).
function ExtOf([string] $p) { if ($p -match '\.([A-Za-z0-9]+)$') { return ('.' + $Matches[1].ToLowerInvariant()) }; return '' }
# The one list of the files that count a line: counted (IsCounted) and no data file. The tree, a part's lines and the
# weeks of the growth all ask this, so a file left out of one is left out of all.
function CountsLines([string] $path) { return ((IsCounted $path) -and ((ExtOf $path) -notin $dataExtensions)) }
# The area of a path: the first area with a glob that matches, else "other".
function AreaOf([string] $path, $compiled) {
    foreach ($a in $compiled) { foreach ($c in $a.globs) { if (GlobMatch $c $path) { return $a.name } } }
    return 'other'
}
# The folder a path is shown under in other's top five: its first two folders ("assets/icons/"), its one folder
# ("assets/"), or "(the root)".
function FolderOf([string] $path) {
    $parts = @(($path -replace '\\', '/') -split '/')
    if ($parts.Count -le 1) { return '(the root)' }
    if ($parts.Count -eq 2) { return ($parts[0] + '/') }
    return ($parts[0] + '/' + $parts[1] + '/')
}
# A numstat path as the file it names now: "a/{b => c}/d" is "a/c/d", "a => b" is "b".
function RenamedTo([string] $p) {
    if ($p -match '^(.*)\{[^{}]* => ([^{}]*)\}(.*)$') { return (($Matches[1] + $Matches[2] + $Matches[3]) -replace '//', '/') }
    if ($p -match '^.* => (.+)$') { return $Matches[1] }
    return $p
}
