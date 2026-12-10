<#
.SYNOPSIS
    What the page checks share: dot-sourced, it defines Get-PageFiles (the repository's tracked files), Get-PageLines
    (a page's lines, each with what it is), Get-PathOf and Get-PagePathMisses (a backticked path that is not
    there). Read by the history check and the page checks, so they read the same files and the same paths.

.DESCRIPTION
    Get-PageFiles <root>: every file git tracks in the repository (`git ls-files`, the index included), forward
    slashes turned to the system's, those still on disk, but local/ and target/; outside a git checkout, every
    text file under the folder but those and .git/.
    Get-PageLines <file>: one object per line, `n` its number, `text`, and `kind`: `fence` (a fenced code block
    and its fences), `review` (the review line), `thread` (a `// ` note or its answer), `runlog` (a table row
    starting on a date, a run log's), `kituse` (a `<!-- kit: use ... -->` line, a text quoted for another
    repository), else `text`.
    Get-PagePathMisses <top> <file>: every backticked path of the page that is not there. A path is read from the
    page's folder, its project's root (the nearest folder above it holding a status.yaml, up to <top>) and <top>;
    it counts as a path of the repository only when its first folder is one of the project's root or of <top>
    (a project's `scripts/` named from another project is not). Not read as a path: a placeholder, a pattern, a
    folder of a machine, a command without -File, a word; what is made at run time (`target/`); the settings and
    commands an agent's tool keeps in a project's own dot folder; the files of the owner's own a checkout never
    holds (`local/repositories.txt`, `local/settings.own.json`).

.NOTES
    Windows PowerShell 5.1. Reads only. The source stays ASCII.
#>

function Get-PageFiles([string] $Root) {
    $top = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\')
    $skip = '^(local|target|\.git)(\\|$)'
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $listed = @(& git -C $top -c core.quotepath=off ls-files 2>$null)
    $code = $LASTEXITCODE
    $ErrorActionPreference = $prevPref
    if ($code -eq 0 -and $listed.Count) {
        return @($listed | ForEach-Object { ([string] $_).Replace('/', '\') } | Where-Object { $_ -notmatch $skip -and (Test-Path -LiteralPath (Join-Path $top $_) -PathType Leaf) })
    }
    return @(Get-ChildItem -LiteralPath $top -Recurse -File -Force | Where-Object { $_.Extension -in @('.md', '.ps1', '.json', '.yaml', '.yml', '.txt', '.html', '.css', '.psd1') } | ForEach-Object { $_.FullName.Substring($top.Length + 1) } | Where-Object { $_ -notmatch $skip })
}

function Get-PageLines([string] $File) {
    $lines = [IO.File]::ReadAllLines($File)
    $fence = $false
    $out = New-Object System.Collections.ArrayList
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        $kind = 'text'
        if ($l -match '^\s*```') { $fence = -not $fence; $kind = 'fence' }
        elseif ($fence) { $kind = 'fence' }
        elseif ($l -match '^>\s*(written|generated) by ') { $kind = 'review' }
        elseif ($l -match '^// ') { $kind = 'thread' }
        elseif ($l -match '^\|\s*20\d\d-\d\d-\d\d') { $kind = 'runlog' }
        elseif ($l -match '^\s*<!-- kit: use ') { $kind = 'kituse' }
        [void] $out.Add([pscustomobject] @{ n = $i + 1; text = $l; kind = $kind })
    }
    return $out
}

# The project a page belongs to: the nearest folder above it holding a status.yaml, up to the top.
function Get-ProjectRoot([string] $Top, [string] $Dir) {
    $d = $Dir
    while ($d -and $d.Length -ge $Top.Length) {
        if (Test-Path -LiteralPath (Join-Path $d 'status.yaml')) { return $d }
        $d = Split-Path -Parent $d
    }
    return $Top
}

# A backticked text read as a path of the repository, or $null when it names none.
function Get-PathOf([string] $Span) {
    $c = $Span.Trim()
    if ($c -match '\s') {
        if ($c -match '-File\s+"([^"]+)"') { $c = $Matches[1] } elseif ($c -match '-File\s+(\S+)') { $c = $Matches[1] } else { return $null }
    }
    if ($c -match '[<>*$%{}|?"'']' -or $c -match '^(~|/|-|https?:|[A-Za-z]:)' -or $c -notmatch '[\\/]') { return $null }
    $c = ($c -replace '(:\d+)+$', '' -replace '#.*$', '').TrimEnd(',', ';', ')', ':')
    if ($c.StartsWith('./')) { $c = $c.Substring(2) }
    # an agent's tool's own settings and commands, in a project's dot folder: made by that tool's step, never tracked here
    if ($c -match '(^|[\\/])target([\\/]|$)' -or $c -match '^\.[A-Za-z][\w-]*[\\/](settings(\.local)?\.json|commands[\\/]?)$' -or $c -in @('local/repositories.txt', 'local/settings.own.json')) { return $null }
    return $c
}

function Get-PagePathMisses([string] $Top, [string] $File) {
    $Top = $Top.TrimEnd('\')
    $dir = Split-Path -Parent $File
    $roots = @((Get-ProjectRoot $Top $dir), $Top) | Select-Object -Unique
    $bases = @($dir) + $roots | Select-Object -Unique
    $misses = New-Object System.Collections.ArrayList
    foreach ($line in (Get-PageLines $File)) {
        if ($line.kind -in @('fence', 'kituse', 'thread')) { continue }
        foreach ($m in [regex]::Matches($line.text, '`([^`]+)`')) {
            $p = Get-PathOf $m.Groups[1].Value
            if (-not $p) { continue }
            $first = ($p -split '[\\/]')[0]
            $known = $false; $there = $false
            foreach ($b in $roots) { if (Test-Path -LiteralPath (Join-Path $b $first)) { $known = $true } }
            foreach ($b in $bases) { if (Test-Path -LiteralPath (Join-Path $b $p)) { $there = $true } }
            if ($known -and -not $there) { [void] $misses.Add([pscustomobject] @{ n = $line.n; path = $p; text = $line.text }) }
        }
    }
    return $misses
}
