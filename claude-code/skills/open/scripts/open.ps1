<#
.SYNOPSIS
    What an open of the agent needs, printed in one go: the skill `/open` runs it before the agent reads a word.

.DESCRIPTION
    Prints, each block under a `## ` heading and nothing else to the console:
      pull       this repository and the ones me/repositories.txt marks `pull`, pulled fast-forward only,
                 one line each (with its unsaved files); without the file, this repository alone
      came in    each repository's commits pulled, ten at most
      table      status.yaml of the folder: name, stage, edits, next's and last's first clause
      memory     the memory files of the index's `[all]` and the folder's bracket, whole, in the index's order;
                 then the files of the folder the index does not list (the pointer notes), by name. The
                 bracket: the one me/repositories.txt gives the folder (or a folder above it), else
                 `lorisse` in this repository, else `work`
      journal    the last journal file's last two `## ` sections
      next       me/next/README.md's rows whose State is not done or parked (the whole table without a State)
      project    me/projects/<folder>.md down to its `## History`
                 (each of these four only when its folder is under me/: a repository with no memory prints
                 no heading for them and no error)
      state     docs/STATE.md's first `## ` block
      reviews    check_reviews.ps1 -Summary's line and read_feedback.ps1 -Summary's line
      gate       target/gate.json: its state, date and seconds
    and a last line `open: <n> k bytes printed`. A block that cannot be read says so in one line. The script always
    exits 0: a non-zero exit would abort the skill's call.

.PARAMETER Root
    The folder the open is made in. Default: the current folder.
.PARAMETER AgentRepo
    The agent's repository (its me/). Default: METHOD_REPO (else LORISSE_REPO, its old name, with one line
    saying so), else the repository this skill belongs to, found
    from the script's own folder by repo_root.ps1 (through the install's junction, or the plugin's skills/).
.PARAMETER NoPull
    No pull and no came-in block (the tests).

.NOTES
    Windows PowerShell 5.1. Reads only, but for the pulls. UTF-8 out, no colour.
#>
[CmdletBinding()]
param(
    [string] $Root = '',
    [string] $AgentRepo = '',
    [switch] $NoPull
)

$ErrorActionPreference = 'Continue'
$utf8 = New-Object System.Text.UTF8Encoding($false)
try { [Console]::OutputEncoding = $utf8 } catch { }
# The source stays ASCII (Windows PowerShell 5.1 reads a file without a BOM in the system codepage): the dot and the
# ellipsis are written by their code points.
$dot = ' ' + [char] 0x00B7 + ' '
$ellipsis = ' ' + [char] 0x2026
$script:text = New-Object System.Text.StringBuilder
# The four blocks of the memory's side, each with its folder under me/. A repository that has no such folder prints
# neither the heading nor a line for it: a copy of the method has no memory, and its open stays quiet about one.
$memorySide = @{ memory = 'memory'; journal = 'journal'; next = 'next'; project = 'projects' }
$script:mute = $false
function Say([string] $s) { if ($script:mute) { return }; [void] $script:text.Append($s).Append("`n") }
function Head([string] $s) {
    $script:mute = $false
    if ($memorySide.ContainsKey($s) -and -not (Test-Path -LiteralPath ($me + '/' + $memorySide[$s]) -PathType Container)) { $script:mute = $true; return }
    Say ''; Say ('## ' + $s)
}
function Fwd([string] $p) { return ($p -replace '\\', '/').TrimEnd('/') }
function ReadText([string] $p) { return ([IO.File]::ReadAllText($p, $utf8) -replace "`r`n", "`n") }
# A row's first clause, split on "; " as the project page does; capped so one long clause does not fill the table.
function First([string] $s) {
    $c = (($s -split ';\s+') | ForEach-Object { $_.Trim().TrimEnd('.') } | Where-Object { $_ } | Select-Object -First 1)
    if (-not $c) { return '-' }
    if ($c.Length -gt 200) { $c = $c.Substring(0, 200) + $script:ellipsis }
    return $c
}
function Git([string] $repo, [string[]] $a) {
    $out = & git.exe -C $repo -c core.quotepath=off @a 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
# The `## ` sections of a text, each with its heading.
function Sections([string] $t) { return @([regex]::Split($t, '(?m)^(?=## )') | Where-Object { $_ -match '^## ' }) }
# The owner's other repositories (me/repositories.txt): one folder a line, then ` | ` and its uses; none without the file.
function Read-Repositories([string] $file) {
    if (-not (Test-Path -LiteralPath $file)) { return }
    foreach ($l in [IO.File]::ReadAllLines($file)) {
        $t = $l.Trim()
        if (-not $t -or $t.StartsWith('#')) { continue }
        $cut = $t -split '\s+\|\s+', 2
        $uses = if ($cut.Count -gt 1) { @($cut[1] -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) } else { @('pull', 'disk', 'memory') }
        $b = @($uses | Where-Object { $_ -match '^bracket\s+\S+$' } | ForEach-Object { ($_ -split '\s+')[1] })
        [pscustomobject] @{ folder = (Fwd $cut[0].Trim()); uses = $uses; bracket = $(if ($b.Count) { $b[0] } else { '' }) }
    }
}
# A folder equal to another or under it, ignoring case.
function Test-Under([string] $p, [string] $top) { return ($p -ieq $top) -or $p.StartsWith($top + '/', [StringComparison]::OrdinalIgnoreCase) }

try { if ($Root) { $Root = (Resolve-Path -LiteralPath $Root).Path } else { $Root = (Get-Location).Path } } catch { $Root = (Get-Location).Path }
$oldName = $false
if (-not $AgentRepo -and $env:METHOD_REPO) { $AgentRepo = $env:METHOD_REPO }
elseif (-not $AgentRepo -and $env:LORISSE_REPO) { $AgentRepo = $env:LORISSE_REPO; $oldName = $true }
. (Join-Path $PSScriptRoot 'repo_root.ps1')
# The skills beside this one (the feedback reader's among them), at their real place.
$skillsDir = Split-Path -Parent (Split-Path -Parent (Resolve-RealPath $PSScriptRoot))
# The repository this skill belongs to: its folder printed on one plain line, the one the pages call the
# repository's own scripts by (the memory sync, a grant), as the install wrote them in the lists.
$skillRepo = Get-SkillRepo $PSScriptRoot
if (-not $AgentRepo) { $AgentRepo = $skillRepo }
$found = [bool] $AgentRepo
if (-not $AgentRepo) { $AgentRepo = $Root }
$Root = Fwd $Root
$AgentRepo = Fwd $AgentRepo
$me = $AgentRepo + '/me'
$others = @(Read-Repositories ($me + '/repositories.txt'))
Say ('# The agent, the open of ' + $Root + ', ' + (Get-Date).ToString('yyyy-MM-dd HH:mm'))
if ($skillRepo) { Say ('the repository: ' + (Fwd $skillRepo)) }
if ($oldName) { Say 'METHOD_REPO is not set: LORISSE_REPO, its old name, is read in its place (rename the setting)' }
if (-not $found) { Say 'the agent''s repository not found from the skill''s folder: METHOD_REPO names it; the open reads this folder''s me/' }

# -- the pulls, then what came in --------------------------------------------------------------------------------
if (-not $NoPull) {
    $came = [ordered]@{}
    Head 'pull'
    $pulled = @($AgentRepo) + @($others | Where-Object { $_.uses -contains 'pull' } | ForEach-Object { $_.folder })
    foreach ($r in $pulled | Select-Object -Unique) {
        $name = Split-Path -Leaf $r
        try {
            if (-not (Test-Path -LiteralPath (Join-Path $r '.git'))) { Say ('{0}: not on this machine' -f $name); continue }
            $before = (Git $r @('rev-parse', 'HEAD')).lines | Select-Object -First 1
            $pull = Git $r @('pull', '--ff-only', '--quiet')
            $after = (Git $r @('rev-parse', 'HEAD')).lines | Select-Object -First 1
            $unsaved = @((Git $r @('status', '--porcelain')).lines | Where-Object { $_ }).Count
            if ($pull.code -ne 0) {
                $why = @($pull.lines | Where-Object { $_.Trim() } | Select-Object -First 1)
                Say ('{0}: pull failed ({1}), {2} unsaved' -f $name, ("$why".Trim()), $unsaved)
            } else {
                $new = @()
                if ($before -and $after -and $before -ne $after) { $new = @((Git $r @('log', '--oneline', '-n', '10', ('{0}..{1}' -f $before, $after))).lines) }
                $came[$name] = $new
                Say ('{0}: pulled, {1} new, {2} unsaved' -f $name, $new.Count, $unsaved)
            }
        } catch { Say ('{0}: pull failed ({1})' -f $name, $_.Exception.Message) }
    }
    Head 'came in'
    $any = $false
    foreach ($k in $came.Keys) {
        if (-not $came[$k].Count) { continue }
        $any = $true
        Say ($k + ':')
        foreach ($l in $came[$k]) { Say ('  ' + $l) }
    }
    if (-not $any) { Say 'nothing' }
}

# -- the table ---------------------------------------------------------------------------------------------------
Head 'table'
try {
    $status = $Root + '/status.yaml'
    if (-not (Test-Path -LiteralPath $status)) { Say 'no status.yaml here' }
    else {
        $n = 0
        foreach ($l in (ReadText $status) -split "`n") {
            # one row per line, as page/project_view.ps1 reads them: quoted next and last, plain stage and edits
            if ($l -notmatch '^\s{2}([\w-]+):\s*\{(.*)\}\s*$') { continue }
            $name = $Matches[1]; $body = $Matches[2]
            $q = @{}
            foreach ($key in @('next', 'last')) {
                if ($body -match ('(?<![\w-])' + $key + ':\s*"((?:[^"\\]|\\.)*)"')) { $q[$key] = $Matches[1] -replace '\\"', '"' } else { $q[$key] = '' }
            }
            $plain = [regex]::Replace($body, '"(?:[^"\\]|\\.)*"', '""')
            foreach ($key in @('stage', 'edits')) {
                if ($plain -match ('(?<![\w-])' + $key + ':\s*([^,}]*)')) { $q[$key] = $Matches[1].Trim().Trim('"') } else { $q[$key] = '-' }
            }
            Say (('{0}' + $dot + '{1}' + $dot + '{2}' + $dot + 'next: {3}' + $dot + 'last: {4}') -f $name, $q.stage, $q.edits, (First $q.next), (First $q.last))
            $n++
        }
        if (-not $n) { Say 'status.yaml holds no row' }
    }
} catch { Say ('the table could not be read: ' + $_.Exception.Message) }

# -- the memory --------------------------------------------------------------------------------------------------
Head 'memory'
try {
    $bracket = 'work'
    $given = @($others | Where-Object { $_.bracket -and (Test-Under $Root $_.folder) } | Select-Object -First 1)
    if ($given.Count) { $bracket = $given[0].bracket }
    elseif ($found -and (Test-Under $Root $AgentRepo)) { $bracket = 'lorisse' }
    $index = $me + '/memory/MEMORY.md'
    if (-not (Test-Path -LiteralPath $index)) { Say ('no memory index at ' + $index) }
    else {
        Say ('read: [all] and [{0}]; the rest on disk, read when its subject comes back' -f $bracket)
        $listed = @()
        foreach ($l in (ReadText $index) -split "`n") {
            if ($l -notmatch '\]\(([^)]+\.md)\)') { continue }
            $file = $Matches[1]; $listed += $file
            if ($l -notmatch ('\[(all|' + [regex]::Escape($bracket) + ')\]\s*$')) { continue }
            $full = $me + '/memory/' + $file
            Say ''
            Say ('### ' + $file)
            if (Test-Path -LiteralPath $full) { Say ((ReadText $full).TrimEnd()) } else { Say '(listed, not on disk)' }
        }
        $unlisted = @(Get-ChildItem -LiteralPath ($me + '/memory') -Filter '*.md' -File | Where-Object { $_.Name -ne 'MEMORY.md' -and $listed -notcontains $_.Name } | ForEach-Object { $_.Name })
        Say ''
        if ($unlisted.Count) { Say ('unlisted (the pointer notes): ' + ($unlisted -join ', ')) } else { Say 'unlisted: none' }
    }
} catch { Say ('the memory could not be read: ' + $_.Exception.Message) }

# -- the journal -------------------------------------------------------------------------------------------------
Head 'journal'
try {
    $last = Get-ChildItem -LiteralPath ($me + '/journal') -Filter '*.md' -File -ErrorAction Stop | Sort-Object Name | Select-Object -Last 1
    if (-not $last) { Say 'no journal file' }
    else {
        Say ('me/journal/' + $last.Name + ', its last two sections:')
        foreach ($s in @(Sections (ReadText $last.FullName) | Select-Object -Last 2)) { Say ($s.TrimEnd()) }
    }
} catch { Say 'no journal folder' }

# -- the live rows of me/next/ -----------------------------------------------------------------------------------
Head 'next'
try {
    $page = $me + '/next/README.md'
    if (-not (Test-Path -LiteralPath $page)) { Say 'no me/next/README.md' }
    else {
        $col = -1; $seen = $false; $n = 0
        foreach ($l in (ReadText $page) -split "`n") {
            if ($l -notmatch '^\|') { continue }
            $cells = @($l.Trim().Trim('|') -split '\|' | ForEach-Object { $_.Trim() })
            if (-not $seen) {
                $seen = $true
                for ($i = 0; $i -lt $cells.Count; $i++) { if ($cells[$i] -match '^(?i)state$') { $col = $i } }
                Say $l.TrimEnd()
                continue
            }
            if ($l -match '^\|[\s:|-]+$') { continue }
            if ($col -ge 0 -and $col -lt $cells.Count -and $cells[$col] -match '^(?i)(done|parked)') { continue }
            Say $l.TrimEnd(); $n++
        }
        if ($col -lt 0) { Say '(no State column: the whole table)' } else { Say ('{0} live rows; parked and done left out' -f $n) }
    }
} catch { Say ('me/next/README.md could not be read: ' + $_.Exception.Message) }

# -- the project's page ------------------------------------------------------------------------------------------
Head 'project'
try {
    # C:/software/app -> software-app.md: the drive dropped, every separator a dash
    $pname = (($Root -replace '^[A-Za-z]:/', '') -replace '/', '-') + '.md'
    $pfile = $me + '/projects/' + $pname
    if (-not (Test-Path -LiteralPath $pfile)) { Say ('none yet: me/projects/{0}; write it at the end of the session from what you learned' -f $pname) }
    else {
        Say ('me/projects/' + $pname + ', down to its history:')
        $t = ReadText $pfile
        $m = [regex]::Match($t, '(?m)^## History')
        if ($m.Success) { $t = $t.Substring(0, $m.Index) }
        Say ($t.TrimEnd())
    }
} catch { Say ('the project page could not be read: ' + $_.Exception.Message) }

# -- the state ---------------------------------------------------------------------------------------------------
Head 'state'
try {
    $sfile = $Root + '/docs/STATE.md'
    if (-not (Test-Path -LiteralPath $sfile)) { Say 'no docs/STATE.md here' }
    else {
        $first = @(Sections (ReadText $sfile) | Select-Object -First 1)
        if ($first.Count) { Say ($first[0].TrimEnd()) } else { Say 'docs/STATE.md has no ## block' }
    }
} catch { Say ('docs/STATE.md could not be read: ' + $_.Exception.Message) }

# -- the reviews and the feedback notes --------------------------------------------------------------------------
Head 'reviews'
function Child([string] $script, [string[]] $a) {
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script @a 2>&1
    return @($out | ForEach-Object { "$_" } | Where-Object { $_.Trim() })
}
try {
    $rc = @('method/checks/check_reviews.ps1', 'scripts/check_reviews.ps1') | ForEach-Object { $Root + '/' + $_ } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($rc) { Say ((Child $rc @('-Summary')) | Select-Object -Last 1) } else { Say 'no review check here' }
    # the folder's own reader first (its /feedback skill, a project's copy), then the one of the skill beside this one
    $fr = @(($Root + '/.claude/skills/feedback/scripts/read_feedback.ps1'), ($Root + '/scripts/read_feedback.ps1'), (Join-Path $skillsDir 'feedback\scripts\read_feedback.ps1')) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($fr) { Say ((Child $fr @('-Root', $Root, '-Summary')) | Select-Object -Last 1) } else { Say 'no feedback reader' }
} catch { Say ('the reviews could not be read: ' + $_.Exception.Message) }

# -- the spend record: one line a finished day; the log is read only when yesterday's line is not there yet -------
try {
    $sr = $AgentRepo + '/page/spend_record.ps1'
    if (Test-Path -LiteralPath $sr) {
        Head 'spend'
        $log = $me + '/logs/spend-' + $env:COMPUTERNAME + '.log'
        $yesterday = (Get-Date).AddDays(-1).ToString('yyyy-MM-dd')
        $lastLine = ''
        if (Test-Path -LiteralPath $log) { $lastLine = "$(@([IO.File]::ReadAllLines($log) | Where-Object { $_.Trim() } | Select-Object -Last 1))" }
        if ($lastLine.StartsWith($yesterday)) { Say ('spend record: up to ' + $yesterday) }
        else { Say ((Child $sr @()) | Select-Object -Last 1) }
    }
} catch { Say ('the spend record could not be written: ' + $_.Exception.Message) }

# -- the gate ----------------------------------------------------------------------------------------------------
Head 'gate'
try {
    $gfile = $Root + '/target/gate.json'
    if (-not (Test-Path -LiteralPath $gfile)) { Say 'no gate record here' }
    else {
        $g = (ReadText $gfile) | ConvertFrom-Json
        Say (('{0}' + $dot + '{1}' + $dot + '{2} s') -f $g.state, $g.at, $g.seconds)
    }
} catch { Say ('target/gate.json could not be read: ' + $_.Exception.Message) }

# -- the size, then everything out at once -----------------------------------------------------------------------
$body = $script:text.ToString()
$kb = [Math]::Round($utf8.GetByteCount($body) / 1000.0, 1)
$all = $body + "`n" + ('open: {0} k bytes printed' -f $kb.ToString([Globalization.CultureInfo]::InvariantCulture))
try { [Console]::Out.Write($all + "`n"); [Console]::Out.Flush() } catch { Write-Output $all }
exit 0
