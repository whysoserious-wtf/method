<#
.SYNOPSIS
    The owner's data folders, named once, in the lists: dot-sourced, it defines Get-DataFolders and
    Test-DataFolder, and the open folders of a data folder with the judgment of a call that names one
    (Get-DataOpen, Get-DataCall, Test-DataOpenKind: hooks CONTRACT C-5.15, C-4.12), and what a read reaches
    of them (Get-DataPathReach, Get-DataReadReach: hooks CONTRACT C-7.1 to C-7.6). Read by the four
    hooks and grant.ps1 beside it, and by the settings lint. It also
    defines Get-ListedScripts and Test-ListedScript, the scripts the lists' allow rules run without
    asking, read by the edit guard and the shell hook (at the end of this file), and Test-BuilderCall
    with $BuilderSentence, whose call it is and what a builder reads when a prompt is refused to it
    (hooks CONTRACT C-5.11), read by the four hooks.

.DESCRIPTION
    The data folders are `env.METHOD_DATA_FOLDERS` of the repository's claude-code/lists/settings.user.json:
    folders separated by `;`, `<METHOD>` read as the repository's folder; the owner's own file
    (local/settings.own.json, Get-OwnEnvValue) naming METHOD_DATA_FOLDERS, its value in place of the lists'. A data
    folder holds the owner's own data, not code: a call naming one is never granted and prompts every time.
    Get-DataFolders <repo>: the folders, full paths with backslashes, an empty list when the value is empty;
    $null when the lists are missing or unreadable or the value is absent, so a caller takes the safe side.
    Test-DataFolder <text> <folders>: true when the text names one of the folders, by its path (either slash,
    the Git Bash form /c/...) or by its folder's name, capitals ignored. No folder name is written in a
    pattern here: each is escaped from the value when the text is read.

.EXAMPLE
    . (Join-Path $PSScriptRoot 'data_folders.ps1')
    $folders = Get-DataFolders $repo
    if (Test-DataFolder 'Get-Content C:/x/data/notes.md' $folders) { 'never' }

.NOTES
    Windows PowerShell 5.1. Reads only. The source stays ASCII.
#>

# -- The owner's own file (hooks CONTRACT C-5.14) ------------------------------------------------------
# local/settings.own.json of the repository: the owner's own rules, which git never tracks. Where a hook reads
# METHOD_DATA_FOLDERS, METHOD_DATA_OPEN, METHOD_PUSH_REPOS or METHOD_DOC_HOSTS, the own file's value comes first
# when the file names it, else the lists'. Get-OwnEnvValue <repo> <name>: { value } when the file is there, reads as JSON and holds
# that name with a text; $null otherwise (no file, a file that cannot be read, the name absent), so the caller
# reads the lists as before. Get-OwnRuleWords <repo>: the words its allow rules name (Get-RuleWords below); an
# empty list with no own file, $null when it cannot be read.
function Get-OwnEnvValue([string] $Repo, [string] $Name) {
    try {
        if (-not $Repo) { return $null }
        $f = Join-Path $Repo 'local\settings.own.json'
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { return $null }
        $s = [IO.File]::ReadAllText($f).TrimStart([char] 0xFEFF) | ConvertFrom-Json
        if ($s -isnot [System.Management.Automation.PSCustomObject]) { return $null }
        if ($s.env -isnot [System.Management.Automation.PSCustomObject]) { return $null }
        $p = $s.env.PSObject.Properties[$Name]
        if (-not $p -or $p.Value -isnot [string]) { return $null }
        return [pscustomobject] @{ value = [string] $p.Value }
    } catch { return $null }
}
function Get-OwnRuleWords([string] $Repo) {
    if (-not $Repo) { return , @() }
    $f = Join-Path $Repo 'local\settings.own.json'
    if (-not (Test-Path -LiteralPath $f)) { return , @() }
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { return $null }
    $w = Get-RuleWords $f
    if ($null -eq $w) { return $null }
    return , $w
}

function Get-DataFolders([string] $Repo) {
    try {
        if (-not $Repo) { return $null }
        $f = Join-Path $Repo 'claude-code\lists\settings.user.json'
        if (-not (Test-Path -LiteralPath $f)) { return $null }
        $s = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json
        $own = Get-OwnEnvValue $Repo 'METHOD_DATA_FOLDERS'
        if ($own) { $raw = $own.value }
        else {
            if (-not $s.env) { return $null }
            $names = @($s.env.PSObject.Properties.Name)
            if ($names -contains 'METHOD_DATA_FOLDERS') { $raw = [string] $s.env.METHOD_DATA_FOLDERS }
            else { return $null }
        }
        $v = $raw.Replace('<METHOD>', $Repo.Replace('\', '/'))
        $out = @()
        foreach ($one in ($v -split ';')) {
            $one = $one.Trim()
            if (-not $one) { continue }
            if ($one -match '^/([A-Za-z])(/.*)?$') { $one = $Matches[1] + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
            $out += [IO.Path]::GetFullPath($one.Replace('/', '\')).TrimEnd('\')
        }
        return , $out
    } catch { return $null }
}

function Test-DataFolder([string] $Text, $Folders) {
    if (-not $Text -or -not $Folders) { return $false }
    foreach ($d in @($Folders)) {
        $fwd = $d.Replace('\', '/')
        $forms = @($d, $fwd, (Split-Path -Leaf $d))
        if ($fwd -match '^([A-Za-z]):(/.*)$') { $forms += ('/' + $Matches[1].ToLowerInvariant() + $Matches[2]) }
        foreach ($form in $forms) {
            if ($form -and $Text.IndexOf($form, [StringComparison]::OrdinalIgnoreCase) -ge 0) { return $true }
        }
    }
    return $false
}

# -- The open folders of a data folder, and a junction seen through (hooks CONTRACT C-5.15, C-4.12) --
# The open folders are `env.METHOD_DATA_OPEN` of the repository's lists, the owner's own file's value first when
# it names it (Get-OwnEnvValue, C-5.14): folders separated by `;`, `<METHOD>` read as the repository's folder,
# each read as a data folder's path is. One opens only when it is strictly under a data folder and holds no
# folder named `confidential` on its path (read as text, the disk never asked); the value absent, empty or
# unreadable opens nothing.
# Get-DataOpen <repo> <folders>: a list of { path (full, backslashes); data (its data folder); label (the
# data folder's name, then the open folder's path from it, forward slashes: `records/dev/notes`) }.
# Get-DataCall <text> <words> <base> <folders> <open> <git>: what a call names of the data folders, as
# { data; open; through }: `data` when it is a data folder's call (C-5.4), `open` the open folder it names
# when it names a data folder only so (C-5.15), `through` when a path written outside every data folder
# has its real place under one (C-4.12). A word is resolved from <base>; a word under an open folder by
# its text, never leaving it by `..`, is the open folder's; any other word under a data folder, or the
# folder's name anywhere else in the text, makes the call a data folder's. <git>, when the call is one git
# call: { dir; verb; rest } (Get-DataGitCall): run in an open folder it is the open folder's only as `add`
# or `commit` carrying a path that stays inside it; run anywhere else in a data folder, a data folder's.
# No path under a data folder is ever asked of the disk here: only the paths written outside them are
# resolved, every junction and link on their way followed (Resolve-RealPath of repo_root.ps1).
function ConvertTo-DataPath([string] $One, [string] $Repo) {
    $one = $One.Trim().Trim('"', "'")
    if (-not $one) { return $null }
    if ($Repo) { $one = $one.Replace('<METHOD>', $Repo.Replace('\', '/')) }
    if ($one -match '^/([A-Za-z])(/.*)?$') { $one = $Matches[1] + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
    if ($one.IndexOfAny([IO.Path]::GetInvalidPathChars()) -ge 0 -or $one.IndexOfAny([char[]]'*?') -ge 0) { return $null }
    try {
        if (-not [IO.Path]::IsPathRooted($one) -or $one -notmatch '^[A-Za-z]:[\\/]') { return $null }
        $full = [IO.Path]::GetFullPath($one.Replace('/', '\'))
        if ($full.Length -gt 3) { $full = $full.TrimEnd('\') }
        return $full
    } catch { return $null }
}
function Test-DataUnder([string] $Full, [string] $Folder, [switch] $Strict) {
    if (-not $Full -or -not $Folder) { return $false }
    $f = $Folder.TrimEnd('\')
    if ($Full.StartsWith($f + '\', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    return (-not $Strict) -and $Full.Equals($f, [StringComparison]::OrdinalIgnoreCase)
}
# The data folder a full path is under (or is), else nothing.
function Find-DataHome([string] $Full, $Folders) {
    foreach ($d in @($Folders)) { if ($d -and (Test-DataUnder $Full $d)) { return $d } }
    return $null
}
# The open folder a full path is under (or is), else nothing.
function Find-DataOpenFull([string] $Full, $Open) {
    foreach ($o in @($Open)) { if ($o -and (Test-DataUnder $Full $o.path)) { return $o } }
    return $null
}
# The value of METHOD_DATA_OPEN: the own file's when it names it, else the lists'; $null when absent or unreadable.
function Get-DataOpenValue([string] $Repo) {
    try {
        if (-not $Repo) { return $null }
        $own = Get-OwnEnvValue $Repo 'METHOD_DATA_OPEN'
        if ($own) { return [string] $own.value }
        $f = Join-Path $Repo 'claude-code\lists\settings.user.json'
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { return $null }
        $s = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json
        if (-not $s.env -or -not ($s.env.PSObject.Properties.Name -contains 'METHOD_DATA_OPEN')) { return $null }
        return [string] $s.env.METHOD_DATA_OPEN
    } catch { return $null }
}
# Its items are written one by one: a caller collects them with @( ), none giving an empty list.
function Get-DataOpen([string] $Repo, $Folders) {
    $out = @()
    if (-not $Folders -or -not @($Folders).Count -or -not $Repo) { return }
    try {
        $value = Get-DataOpenValue $Repo
        if (-not $value) { return }
        foreach ($one in ($value -split ';')) {
            $full = ConvertTo-DataPath $one $Repo
            if (-not $full) { continue }
            if ($full -match '(?i)(^|\\)confidential(\\|$)') { continue }
            $home_ = $null
            foreach ($d in @($Folders)) { if ($d -and (Test-DataUnder $full $d -Strict)) { $home_ = $d; break } }
            if (-not $home_) { continue }
            $label = (Split-Path -Leaf $home_) + '/' + $full.Substring($home_.TrimEnd('\').Length + 1).Replace('\', '/')
            $out += [pscustomobject]@{ path = $full; data = $home_; label = $label }
        }
    } catch { return }
    return $out
}
# A word of a call that reads as a path: a slash in it, a drive, or `.`, `..`, `~` alone.
function Test-DataPathWord([string] $W) {
    if (-not $W -or $W.StartsWith('-')) { return $false }
    if ($W.IndexOfAny([IO.Path]::GetInvalidPathChars()) -ge 0) { return $false }
    if ($W -match '[\\/]' -or $W -match '^[A-Za-z]:' -or $W -in @('.', '..', '~')) { return $true }
    return $false
}
# A word's full path, resolved from the base by its text alone, and the open folder it names: under an open
# folder at its end, and never leaving it by `..` once inside (`desk/../desk/x` leaves it).
function Resolve-DataWord([string] $W, [string] $Base, $Open) {
    $res = [pscustomobject]@{ full = $null; open = $null }
    $w = $W
    if ($w -match '^/([A-Za-z])(/.*)?$') { $w = $Matches[1] + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
    if ($w -match '^~(?=[\\/]|$)') { $h = if ($env:USERPROFILE) { $env:USERPROFILE } else { [Environment]::GetFolderPath('UserProfile') }; $w = $h + $w.Substring(1) }
    $w = $w.Replace('/', '\')
    $cur = ''
    $segs = @()
    if ($w -match '^([A-Za-z]:)\\?(.*)$') { $cur = $Matches[1] + '\'; $segs = @($Matches[2] -split '\\') }
    elseif ($w.StartsWith('\')) { return $res }
    else {
        if (-not $Base) { return $res }
        try { $cur = [IO.Path]::GetFullPath($Base) } catch { return $res }
        $segs = @($w -split '\\')
    }
    $inside = $null
    $left = $false
    foreach ($s in $segs) {
        if (-not $s -or $s -eq '.') { continue }
        # Joined as text: Join-Path asks the drive of the path, which may not be on this machine.
        if ($s -eq '..') { $i = $cur.TrimEnd('\').LastIndexOf('\'); if ($i -ge 2) { $cur = $cur.Substring(0, $i); if ($cur.Length -eq 2) { $cur += '\' } } }
        else { $cur = $cur.TrimEnd('\') + '\' + $s }
        if ($cur.Length -gt 3) { $cur = $cur.TrimEnd('\') }
        $now = Find-DataOpenFull $cur $Open
        if ($inside -and (-not $now -or -not [object]::ReferenceEquals($now, $inside))) { $left = $true }
        if ($now -and -not $inside) { $inside = $now }
    }
    if ($cur.Length -gt 3) { $cur = $cur.TrimEnd('\') }
    try { $cur = [IO.Path]::GetFullPath($cur); if ($cur.Length -gt 3) { $cur = $cur.TrimEnd('\') } } catch { return $res }
    $res.full = $cur
    $end = Find-DataOpenFull $cur $Open
    if ($end -and -not $left) { $res.open = $end }
    return $res
}
# A path's real place, every junction and link on its way followed; the path itself when it cannot be read.
function Get-DataRealPath([string] $Full) {
    if (-not (Get-Command Resolve-RealPath -ErrorAction SilentlyContinue)) { return $Full }
    try { return (Resolve-RealPath $Full) } catch { return $Full }
}
# One git call's folder, verb and the words after the verb, from the words after `git`: the folder from
# each `-C` (relative ones from the one before), else the base.
function Get-DataGitCall([string[]] $GitArgs, [string] $Base) {
    $a = @($GitArgs)
    $dir = $Base
    $i = 0
    while ($i -lt $a.Count) {
        $t = [string] $a[$i]
        if ($t -ceq '-C') {
            if ($i + 1 -ge $a.Count) { return $null }
            $r = Resolve-DataWord ([string] $a[$i + 1]) $dir @()
            if (-not $r.full) { return $null }
            $dir = $r.full
            $i += 2; continue
        }
        if ($t.StartsWith('-')) { $i++; continue }
        break
    }
    if (-not $dir) { return $null }
    $verb = if ($i -lt $a.Count) { [string] $a[$i] } else { '' }
    $rest = if ($i + 1 -lt $a.Count) { @($a[($i + 1)..($a.Count - 1)]) } else { @() }
    try { $dir = [IO.Path]::GetFullPath($dir); if ($dir.Length -gt 3) { $dir = $dir.TrimEnd('\') } } catch { return $null }
    return [pscustomobject]@{ dir = $dir; verb = $verb; rest = $rest }
}
# The paths an `add` or a `commit` carries, each inside the open folder; false when it carries none, when one
# leaves the folder, or when the call takes more than its paths (`commit -a`, a pathspec read from a file or
# git's own magic `:`).
$DataGitValued = @('-m', '--message', '-F', '--file', '--author', '--date', '--cleanup', '--trailer', '-C', '-c', '--reuse-message', '--reedit-message', '--fixup', '--squash', '-t', '--template', '--chmod')
function Test-DataGitPaths($Git, $OpenOne) {
    if (-not $Git -or -not $OpenOne -or $Git.verb -cnotin @('add', 'commit')) { return $false }
    $words = @($Git.rest)
    $paths = @()
    $ends = $false
    for ($i = 0; $i -lt $words.Count; $i++) {
        $w = [string] $words[$i]
        if (-not $ends) {
            if ($w -ceq '--') { $ends = $true; continue }
            if ($w.StartsWith('--')) {
                $name = ($w -split '=', 2)[0]
                if ($name -like '--pathspec-from-file*' -or ($Git.verb -ceq 'commit' -and $name -ceq '--all')) { return $false }
                if ($DataGitValued -ccontains $name -and $w.IndexOf('=') -lt 0) { $i++ }
                continue
            }
            if ($w.StartsWith('-') -and $w.Length -gt 1) {
                $letters = $w.Substring(1)
                if ($Git.verb -ceq 'commit' -and $letters.IndexOf('a') -ge 0) { return $false }
                # The last letter of a group taking a value takes the next word when nothing is joined to it.
                for ($j = 0; $j -lt $letters.Length; $j++) {
                    if ($DataGitValued -ccontains ('-' + $letters[$j])) { if ($j -eq $letters.Length - 1) { $i++ }; break }
                }
                continue
            }
        }
        $paths += $w
    }
    if (-not $paths.Count) { return $false }
    foreach ($p in $paths) {
        if ($p.StartsWith(':')) { return $false }
        $r = Resolve-DataWord $p $Git.dir @($OpenOne)
        if (-not $r.full -or -not $r.open) { return $false }
    }
    return $true
}
function Get-DataCall([string] $Text, [string[]] $Words, [string] $Base, $Folders, $Open, $Git) {
    $res = [pscustomobject]@{ data = $false; open = $null; through = $false }
    if (-not $Folders -or -not @($Folders).Count) { return $res }
    $rest = [string] $Text
    $openHit = $null
    foreach ($w0 in @($Words)) {
        $w = ([string] $w0).Trim().Trim('"', "'")
        if (-not (Test-DataPathWord $w)) { continue }
        $r = Resolve-DataWord $w $Base $Open
        if (-not $r.full) { continue }
        if ($r.open) {
            if (-not $openHit) { $openHit = $r.open }
            $rest = $rest.Replace($w, ' ')
            continue
        }
        if (Find-DataHome $r.full $Folders) { $res.data = $true; continue }
        # Written outside every data folder: its real place, junctions followed.
        $real = Get-DataRealPath $r.full
        if ($real -and -not $real.Equals($r.full, [StringComparison]::OrdinalIgnoreCase)) {
            if (Find-DataOpenFull $real $Open) { continue }
            if (Find-DataHome $real $Folders) { $res.data = $true; $res.through = $true }
        }
    }
    if (Test-DataFolder $rest $Folders) { $res.data = $true }
    if ($Git) {
        $o = Find-DataOpenFull $Git.dir $Open
        if ($o) {
            if (Test-DataGitPaths $Git $o) { if (-not $openHit) { $openHit = $o } }
            else { $res.data = $true }
        }
        elseif (Find-DataHome $Git.dir $Folders) { $res.data = $true }
        else {
            $real = Get-DataRealPath $Git.dir
            if ($real -and -not $real.Equals($Git.dir, [StringComparison]::OrdinalIgnoreCase) -and -not (Find-DataOpenFull $real $Open) -and (Find-DataHome $real $Folders)) { $res.data = $true; $res.through = $true }
        }
    }
    if (-not $res.data -and $openHit) { $res.open = $openHit }
    return $res
}
# True when a kind names an open folder: its label (`@ records/dev/notes`, `Edit records/dev/notes`) or its path.
function Test-DataOpenKind([string] $Kind, $Open) {
    if (-not $Kind) { return $false }
    foreach ($o in @($Open)) {
        if (-not $o) { continue }
        foreach ($form in @($o.label, $o.path, $o.path.Replace('\', '/'))) {
            if ($form -and $Kind.IndexOf($form, [StringComparison]::OrdinalIgnoreCase) -ge 0) { return $true }
        }
    }
    return $false
}

# -- What a read reaches of the data folders (hooks CONTRACT C-7.1 to C-7.6) ---------------------------
# A path is read as text, never asked of the disk under a data folder: its segments from a base, its drive
# first (`C:`), `.` and `..` resolved, each name as Windows reads it (a stream suffix off, trailing dots and
# spaces off), an 8.3 short name read as a wildcard of its letters (`RECORD~1` as `RECORD*`), a device path
# (`\\?\`, `\\.\`) and a drive's administrative share (`\\host\C$\`) read as the drive's path; any other
# network path is odd: no folder can be compared with it. A segment holding `*`, `?`, `[...]` or `{...}` is a
# wildcard, matched against a data folder's names, `**` any number of them.
# Get-DataPathReach <text> <base> <folders> <open>: { data (the data folder reached, or $null); open (the
# open folder it names only, or $null); how (`in`: the folder or under it; `holds`: a folder holding it;
# `pattern`: a wildcard that can reach it); through (by a junction); odd (why it cannot be compared) }. A path
# or a pattern whose fixed part is under an open folder of the data folder it reaches, written with no `..`,
# names that open folder only. Only a path that reaches no data folder as written is resolved on the disk:
# its fixed part's real place, every junction and link on its way followed (Get-DataRealPath).
function Get-DataHomeDir {
    if ($env:USERPROFILE) { return $env:USERPROFILE.TrimEnd('\') }
    return [Environment]::GetFolderPath('UserProfile')
}
function Test-DataWildSeg([string] $S) {
    if (-not $S) { return $false }
    return ($S.IndexOfAny([char[]]'*?') -ge 0) -or ($S -match '\[[^\]]*\]') -or ($S -match '\{[^}]*\}')
}
# One name of a path as Windows reads it, or '' when it names nothing.
function ConvertTo-DataName([string] $N) {
    $c = $N.IndexOf(':')
    if ($c -ge 0) { $N = $N.Substring(0, $c) }
    $N = $N.TrimEnd('.', ' ')
    if ($N -match '^([^~]{1,6})~\d+(\.[^.]{0,3})?$') { $N = $Matches[1] + '*' }
    return $N
}
function ConvertTo-DataSegments([string] $Text, [string] $Base) {
    $out = [pscustomobject]@{ segs = $null; odd = ''; dotdot = $false }
    $t = ([string] $Text).Trim()
    if (-not $t -or $t.IndexOfAny([IO.Path]::GetInvalidPathChars()) -ge 0) { return $out }
    if ($t -match '^/([A-Za-z])(/.*)?$') { $t = $Matches[1] + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
    if ($t -match '^~(?=[\\/]|$)') { $t = (Get-DataHomeDir) + $t.Substring(1) }
    $t = $t.Replace('/', '\')
    if ($t -match '^\\\\[?.]\\(.*)$') {
        $t = $Matches[1]
        if ($t -match '^(?i)UNC\\(.*)$') { $t = '\\' + $Matches[1] }
        elseif ($t -notmatch '^[A-Za-z]:') { $out.odd = 'a device path'; return $out }
    }
    if ($t -match '^\\\\[^\\]+\\([A-Za-z])\$(\\.*)?$') { $t = $Matches[1] + ':' + $(if ($Matches[2]) { $Matches[2] } else { '\' }) }
    if ($t.StartsWith('\\')) { $out.odd = 'a network path'; return $out }
    $segs = New-Object System.Collections.ArrayList
    if ($t -match '^([A-Za-z]):(.*)$') {
        [void] $segs.Add($Matches[1].ToUpperInvariant() + ':')
        $rest = $Matches[2]
    }
    else {
        if (-not $Base) { return $out }
        $b = ConvertTo-DataSegments $Base ''
        if (-not $b.segs) { return $out }
        if ($t.StartsWith('\')) { [void] $segs.Add($b.segs[0]) }
        else { foreach ($x in @($b.segs)) { [void] $segs.Add($x) } }
        $rest = $t
    }
    foreach ($piece in ($rest -split '\\')) {
        if (-not $piece -or $piece -eq '.') { continue }
        if ($piece -eq '..') { $out.dotdot = $true; if ($segs.Count -gt 1) { $segs.RemoveAt($segs.Count - 1) }; continue }
        $n = ConvertTo-DataName $piece
        if ($n) { [void] $segs.Add($n) }
    }
    $out.segs = @($segs)
    return $out
}
function Split-DataSegs([string] $Full) { return @($Full.TrimEnd('\') -split '\\' | Where-Object { $_ }) }
function Join-DataSegs($Segs) {
    $s = @($Segs)
    if ($s.Count -le 1) { return ([string] $s[0]) + '\' }
    return ($s -join '\')
}
# One name against one segment of a pattern: equal, or matched as a wildcard (a bracket class any letter, a
# brace group any text), capitals ignored.
function Test-DataSegLike([string] $Pat, [string] $Name) {
    if ($Pat.Equals($Name, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    if (-not (Test-DataWildSeg $Pat)) { return $false }
    $rx = New-Object System.Text.StringBuilder '^'
    $i = 0
    while ($i -lt $Pat.Length) {
        $c = $Pat[$i]
        if ($c -eq '*') { [void] $rx.Append('.*') }
        elseif ($c -eq '?') { [void] $rx.Append('.') }
        elseif ($c -eq '[') { $k = $Pat.IndexOf(']', $i + 1); if ($k -gt $i + 1) { [void] $rx.Append('.'); $i = $k } else { [void] $rx.Append('\[') } }
        elseif ($c -eq '{') { $k = $Pat.IndexOf('}', $i + 1); if ($k -gt $i) { [void] $rx.Append('.*'); $i = $k } else { [void] $rx.Append('\{') } }
        else { [void] $rx.Append([regex]::Escape([string] $c)) }
        $i++
    }
    [void] $rx.Append('$')
    return [regex]::IsMatch($Name, $rx.ToString(), 'IgnoreCase')
}
# True when the segments can name the data folder's, a path under it, or a folder holding it.
function Test-DataSegsReach($PatSegs, $DirSegs, [int] $At = 0, [int] $In = 0) {
    $pat = @($PatSegs); $dir = @($DirSegs)
    while ($true) {
        if ($In -ge $dir.Count -or $At -ge $pat.Count) { return $true }
        if ($pat[$At] -eq '**') {
            if (Test-DataSegsReach $pat $dir ($At + 1) $In) { return $true }
            $In++; continue
        }
        if (-not (Test-DataSegLike ([string] $pat[$At]) ([string] $dir[$In]))) { return $false }
        $At++; $In++
    }
}
function Get-DataPathReach([string] $Text, [string] $Base, $Folders, $Open, [switch] $NoReal) {
    $r = [pscustomobject]@{ data = $null; open = $null; how = ''; through = $false; odd = '' }
    if (-not $Folders -or -not @($Folders).Count) { return $r }
    $s = ConvertTo-DataSegments $Text $Base
    if ($s.odd) { $r.odd = $s.odd; return $r }
    if (-not $s.segs) { return $r }
    # PowerShell's names ignore capitals: every name below is its own.
    $pSegs = @($s.segs)
    $fixed = $pSegs.Count
    for ($i = 0; $i -lt $pSegs.Count; $i++) { if (Test-DataWildSeg $pSegs[$i]) { $fixed = $i; break } }
    foreach ($folder in @($Folders)) {
        if (-not $folder) { continue }
        $dSegs = @(Split-DataSegs $folder)
        if (-not (Test-DataSegsReach $pSegs $dSegs)) { continue }
        $hit = $null
        if (-not $s.dotdot) {
            foreach ($one in @($Open)) {
                if (-not $one -or -not ([string] $one.data).Equals($folder, [StringComparison]::OrdinalIgnoreCase)) { continue }
                $oSegs = @(Split-DataSegs $one.path)
                if ($fixed -lt $oSegs.Count) { continue }
                $same = $true
                for ($k = 0; $k -lt $oSegs.Count; $k++) { if (-not ([string] $pSegs[$k]).Equals([string] $oSegs[$k], [StringComparison]::OrdinalIgnoreCase)) { $same = $false; break } }
                if ($same) { $hit = $one; break }
            }
        }
        if ($hit) { if (-not $r.open) { $r.open = $hit }; continue }
        $r.data = $folder
        $r.how = if ($fixed -lt $pSegs.Count) { 'pattern' } elseif ($pSegs.Count -lt $dSegs.Count) { 'holds' } else { 'in' }
        return $r
    }
    if ($r.open -or $NoReal -or $fixed -lt 1) { return $r }
    # Written outside every data folder: the real place of its fixed part, every junction and link followed.
    $fixedText = Join-DataSegs @($pSegs[0..($fixed - 1)])
    $real = Get-DataRealPath $fixedText
    if ($real -and -not $real.TrimEnd('\').Equals($fixedText.TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase)) {
        $tail = if ($fixed -lt $pSegs.Count) { '\' + (@($pSegs[$fixed..($pSegs.Count - 1)]) -join '\') } else { '' }
        $r2 = Get-DataPathReach ($real.TrimEnd('\') + $tail) '' $Folders $Open -NoReal
        if ($r2.data) { $r.data = $r2.data; $r.how = $r2.how; $r.through = $true }
        elseif ($r2.open) { $r.open = $r2.open; $r.through = $true }
    }
    return $r
}
# The paths a reading tool's call reads (C-7.1): Read's file_path; Grep's path, else the call's folder, and its
# glob when it holds an absolute path; Glob's path, else the call's folder, and its pattern from there (an
# absolute pattern as it is). $null when the tool needs a path and the call gives none.
function Test-DataAbsolute([string] $T) { return [bool] ($T -and ($T.Trim() -match '^([A-Za-z]:|[\\/]|~)')) }
function Get-DataReadTargets([string] $Tool, $In, [string] $Base) {
    $get = {
        param($n)
        if ($In -and $In.PSObject.Properties.Name -contains $n -and $null -ne $In.$n) { return [string] $In.$n }
        return ''
    }
    switch ($Tool) {
        'Read' {
            $p = & $get 'file_path'
            if (-not $p.Trim()) { return $null }
            return , @($p)
        }
        'Grep' {
            $p = & $get 'path'
            $t = @($(if ($p.Trim()) { $p } else { $Base }))
            $g = & $get 'glob'
            if (Test-DataAbsolute $g) { $t += $g }
            return , $t
        }
        'Glob' {
            $pat = & $get 'pattern'
            if (-not $pat.Trim()) { return $null }
            $p = & $get 'path'
            $root = if ($p.Trim()) { $p } else { $Base }
            $full = if (Test-DataAbsolute $pat) { $pat } else { $root.TrimEnd('\', '/') + '\' + $pat }
            return , @($root, $full)
        }
    }
    return $null
}
# What a reading tool's call reaches: { data; open; how; through; odd; path (the path that reached); none (the
# tool needs a path and the call gives none) }. The call's folder is its cwd, else this process's.
function Get-DataReadReach([string] $Tool, $In, [string] $Cwd, $Folders, $Open) {
    $res = [pscustomobject]@{ data = $null; open = $null; how = ''; through = $false; odd = ''; path = ''; none = $false }
    $base = if ($Cwd) { $Cwd } else { [Environment]::CurrentDirectory }
    $targets = Get-DataReadTargets $Tool $In $base
    if ($null -eq $targets) { $res.none = $true; return $res }
    foreach ($t in @($targets)) {
        $r = Get-DataPathReach $t $base $Folders $Open
        if ($r.odd -and -not $res.odd) { $res.odd = $r.odd; $res.path = $t }
        if ($r.data) { $res.data = $r.data; $res.how = $r.how; $res.through = $r.through; $res.path = $t; return $res }
        if ($r.open -and -not $res.open) { $res.open = $r.open; if (-not $res.path) { $res.path = $t } }
    }
    return $res
}

# -- The scripts the lists let run without asking (hooks CONTRACT C-4.8, C-6.12) ------------------
# The files an allow rule of the lists names: in every `Bash(...)` or `PowerShell(...)` rule of
# `permissions.allow`, each word ending with a script's extension, and the rule's program when it is
# given by its path (its first word holding a slash), its quotes off,
# `<METHOD>` the repository's folder, `<USER_SKILLS>` the user-level skills folder. The lists read: the
# repository's claude-code/lists/settings.user.json (the user-level lists the install writes), the owner's own
# local/settings.own.json beside them when it is there (unreadable: every script file asked), and the
# .claude/settings.json and .claude/settings.local.json of every repository above the places given (a
# folder holding a .git or a status.yaml, the home folder never). An absolute word names that file; a
# relative one any file whose path ends with it (from the repository's own settings, also the file under
# that repository). A word holding a wildcard and ending with a script's extension is a pattern.
# Get-ListedScripts <repo> <places>: an object { ok; exact; globs; tails }, ok false when a list cannot be
# read (the user-level one missing or not JSON, a repository's one present and not JSON), so a caller asks
# for every script file. Test-ListedScript <full> <listed>: true when the file is one of them, or, the
# lists unreadable, when it is a script file (Test-ScriptFile: its extension).
$ScriptExtensions = @('.ps1', '.psm1', '.psd1', '.sh', '.bash', '.bat', '.cmd', '.py', '.js', '.mjs', '.cjs', '.rb', '.pl')
function Test-ScriptFile([string] $Full) {
    # By the text, not [IO.Path]: a word of a rule may hold a placeholder's `<` and `>`.
    if ($Full -notmatch '(\.[A-Za-z0-9]+)$') { return $false }
    return [bool] ($ScriptExtensions -contains $Matches[1].ToLowerInvariant())
}
# The words of a rule's body, double and single quotes taken off.
function Split-RuleWords([string] $Body) {
    $out = @()
    foreach ($m in [regex]::Matches($Body, '"[^"]*"|''[^'']*''|\S+')) { $out += $m.Value.Trim('"', "'") }
    return $out
}
function ConvertTo-ListedPath([string] $Word, [string] $Repo) {
    $w = $Word
    if ($Repo) { $w = $w.Replace('<METHOD>', $Repo.Replace('\', '/')) }
    $homeDir = if ($env:USERPROFILE) { $env:USERPROFILE.TrimEnd('\') } else { [Environment]::GetFolderPath('UserProfile') }
    $w = $w.Replace('<USER_SKILLS>', (Join-Path $homeDir '.claude\skills').Replace('\', '/'))
    if ($w -match '^/([A-Za-z])(/.*)?$') { $w = $Matches[1] + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
    if ($w -match '^~(?=[\\/]|$)') { $w = $homeDir + $w.Substring(1) }
    return $w.Replace('/', '\')
}
# One settings file's allow rules, as the words they name; $null when the file cannot be read.
function Get-RuleWords([string] $File) {
    try {
        $s = Get-Content -LiteralPath $File -Raw -Encoding UTF8 | ConvertFrom-Json
        $words = @()
        if (-not $s -or -not $s.permissions -or -not $s.permissions.allow) { return , $words }
        foreach ($rule in @($s.permissions.allow)) {
            if ([string] $rule -notmatch '^(Bash|PowerShell)\((.*)\)$') { continue }
            $first = $true
            foreach ($w in @(Split-RuleWords $Matches[2])) {
                $program = $first
                $first = $false
                if (-not $w -or $w -eq '*') { continue }
                $isScript = Test-ScriptFile $w.TrimEnd('*')
                if ($w.IndexOfAny([char[]]'*?') -ge 0) { if ($isScript) { $words += $w }; continue }
                # A script by its extension, or the rule's program itself given by its path.
                if ($isScript -or ($program -and $w -match '[\\/]')) { $words += $w }
            }
        }
        return , $words
    } catch { return $null }
}
function Get-ListedScripts([string] $Repo, [string[]] $Places) {
    $listed = [pscustomobject]@{ ok = $true; exact = (New-Object System.Collections.ArrayList); globs = (New-Object System.Collections.ArrayList); tails = (New-Object System.Collections.ArrayList) }
    $add = {
        param($w, $root)
        $p = ConvertTo-ListedPath $w $Repo
        if ($p.IndexOfAny([char[]]'*?') -ge 0) {
            if (-not [IO.Path]::IsPathRooted($p)) { [void] $listed.globs.Add('*\' + $p.TrimStart('.', '\')) ; if ($root) { [void] $listed.globs.Add((Join-Path $root $p)) } }
            else { [void] $listed.globs.Add($p) }
            return
        }
        if ([IO.Path]::IsPathRooted($p)) {
            try { [void] $listed.exact.Add([IO.Path]::GetFullPath($p).TrimEnd('\')) } catch { }
            return
        }
        $tail = $p
        while ($tail.StartsWith('.\')) { $tail = $tail.Substring(2) }
        $tail = $tail.TrimStart('\')
        if ($tail) { [void] $listed.tails.Add('\' + $tail) }
        if ($root) { try { [void] $listed.exact.Add([IO.Path]::GetFullPath((Join-Path $root $p)).TrimEnd('\')) } catch { } }
    }
    # The user-level lists: missing or unreadable, the safe side.
    $user = if ($Repo) { Join-Path $Repo 'claude-code\lists\settings.user.json' } else { '' }
    $words = $null
    if ($user -and (Test-Path -LiteralPath $user -PathType Leaf)) { $words = Get-RuleWords $user }
    if ($null -eq $words) { $listed.ok = $false } else { foreach ($w in $words) { & $add $w '' } }
    # The owner's own allow rules (local/settings.own.json, which the install merges into the user-level lists):
    # none, nothing more; a file that cannot be read, the safe side, every script file asked.
    $ownWords = if ($Repo) { Get-OwnRuleWords $Repo } else { @() }
    if ($null -eq $ownWords) { $listed.ok = $false } else { foreach ($w in @($ownWords)) { & $add $w '' } }
    # The repositories' own settings, above each place.
    $homeDir = if ($env:USERPROFILE) { $env:USERPROFILE.TrimEnd('\') } else { [Environment]::GetFolderPath('UserProfile') }
    $seen = @{}
    foreach ($place in @($Places)) {
        if (-not $place) { continue }
        try { $dir = [IO.Path]::GetFullPath($place) } catch { continue }
        if ($dir.Length -gt 3) { $dir = $dir.TrimEnd('\') }
        while ($dir) {
            if (-not $seen.ContainsKey($dir.ToLowerInvariant())) {
                $seen[$dir.ToLowerInvariant()] = $true
                $isRepo = (Test-Path -LiteralPath (Join-Path $dir '.git')) -or (Test-Path -LiteralPath (Join-Path $dir 'status.yaml'))
                if ($isRepo -and -not $dir.Equals($homeDir, [StringComparison]::OrdinalIgnoreCase)) {
                    foreach ($leaf in 'settings.json', 'settings.local.json') {
                        $f = Join-Path $dir ('.claude\' + $leaf)
                        if (-not (Test-Path -LiteralPath $f)) { continue }
                        $rw = if (Test-Path -LiteralPath $f -PathType Leaf) { Get-RuleWords $f } else { $null }
                        if ($null -eq $rw) { $listed.ok = $false; continue }
                        foreach ($w in $rw) { & $add $w $dir }
                    }
                }
            }
            $parent = Split-Path -Parent $dir
            if (-not $parent -or $parent -eq $dir -or $parent.Length -le 3) { break }
            $dir = $parent
        }
    }
    return $listed
}
function Test-ListedScript([string] $Full, $Listed) {
    if (-not $Full) { return $false }
    if (-not $Listed -or -not $Listed.ok) { if (Test-ScriptFile $Full) { return $true } }
    if (-not $Listed) { return $false }
    $f = $Full.TrimEnd('\')
    $leaf = Split-Path -Leaf $f
    $real = $null
    foreach ($p in @($Listed.exact)) {
        if ($f.Equals($p, [StringComparison]::OrdinalIgnoreCase)) { return $true }
        # A junction on either path (the user-level skills folder): compared by the real places, same leaf only.
        if ((Split-Path -Leaf $p).Equals($leaf, [StringComparison]::OrdinalIgnoreCase) -and (Get-Command Resolve-RealPath -ErrorAction SilentlyContinue)) {
            try {
                if ($null -eq $real) { $real = Resolve-RealPath $f }
                if ($real.Equals((Resolve-RealPath $p), [StringComparison]::OrdinalIgnoreCase)) { return $true }
            } catch { }
        }
    }
    foreach ($t in @($Listed.tails)) { if ($f.EndsWith($t, [StringComparison]::OrdinalIgnoreCase)) { return $true } }
    foreach ($g in @($Listed.globs)) {
        # A malformed pattern of a rule (a lone `[`) matches nothing, never a failure (C-6.8).
        $hit = $false
        try { $hit = ($f -like $g) } catch { $hit = $false }
        if ($hit) { return $true }
    }
    return $false
}

# -- Whose call it is (hooks CONTRACT C-5.11, C-4.10, C-6.19) ---------------------------------------
# Test-BuilderCall <call>: true when what Claude Code sends with the call (its JSON, read) names the agent
# that made it as `builder` (`agent_type`), or its permission mode as `dontAsk` (`permission_mode`),
# capitals ignored; a field absent or empty: false. The four hooks use this one function: where a prompt
# is about to happen for such a call, it is refused instead, with $BuilderSentence.
$BuilderSentence = 'This call is not part of your pass: do not try it again, and do not reach the same end by another command, tool or path; carry on with the rest of the pass, and give this call word for word in your report under "left for the agent".'
function Test-BuilderCall($Call) {
    if ($null -eq $Call) { return $false }
    $agent = ''
    $mode = ''
    try { if ($Call.PSObject.Properties.Name -contains 'agent_type') { $agent = ([string] $Call.agent_type).Trim() } } catch { $agent = '' }
    try { if ($Call.PSObject.Properties.Name -contains 'permission_mode') { $mode = ([string] $Call.permission_mode).Trim() } } catch { $mode = '' }
    if ($agent -and $agent.Equals('builder', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    if ($mode -and $mode.Equals('dontAsk', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    return $false
}
