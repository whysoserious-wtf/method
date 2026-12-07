<#
.SYNOPSIS
    What the start of a session on a project of the method needs, printed in one go: the skill `/method` runs it
    before the agent reads a word. It reads the project, and nothing of an agent's own.

.DESCRIPTION
    Prints, each block under a `## ` heading and nothing else to the console:
      pull       this repository and the ones me/repositories.txt marks `pull`, pulled fast-forward only,
                 one line each (with its unsaved files); without the file, this repository alone
      came in    each repository's commits pulled, ten at most
      table      status.yaml of the folder: name, stage, edits, next's and last's first clause
      state      docs/STATE.md's first `## ` block
      reviews    the line of the method's own review report (method/checks/check_reviews.ps1 of this skill's
                 repository, given -Root <the folder> -Summary) and the line of the /feedback skill's own reader
                 beside this skill (-Root <the folder> -Summary); one missing, one line says so
      spend      only when the open is made for this skill's own repository: the line of its spend record
                 (claude-code/tokens/spend_record.ps1 there), run when yesterday's line is not in the record yet;
                 the record missing there, one line says so
    No script of the folder read is run, whatever it holds: only this skill's scripts and the method's.
      gate       target/gate.json: its state, date and seconds
    and a last line `method: <n> k bytes printed`. A block that cannot be read says so in one line. The script
    always exits 0: a non-zero exit would abort the skill's call.

.PARAMETER Root
    The folder the open is made in. Default: the current folder.
.PARAMETER AgentRepo
    The repository this skill runs from (its me/repositories.txt; the spend block only when it is this skill's
    own repository). Default: METHOD_REPO (else
    LORISSE_REPO, its old name, with one line saying so), else the repository this skill belongs to, found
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
function Say([string] $s) { [void] $script:text.Append($s).Append("`n") }
function Head([string] $s) { Say ''; Say ('## ' + $s) }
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
        $uses = if ($cut.Count -gt 1) { @($cut[1] -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) } else { @('pull', 'disk') }
        [pscustomobject] @{ folder = (Fwd $cut[0].Trim()); uses = $uses }
    }
}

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
Say ('# The method, the open of ' + $Root + ', ' + (Get-Date).ToString('yyyy-MM-dd HH:mm'))
if ($skillRepo) { Say ('the repository: ' + (Fwd $skillRepo)) }
if ($oldName) { Say 'METHOD_REPO is not set: LORISSE_REPO, its old name, is read in its place (rename the setting)' }
if (-not $found) { Say 'the skill''s repository not found from the skill''s folder: METHOD_REPO names it; the open pulls this folder alone' }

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
# Only this skill's own scripts and the method's run, found from the skill's own place and given the folder to
# read: the review report of the method beside this skill, the /feedback skill's reader beside it. No script of
# the folder read is run, whatever it holds; one missing, its line says so and the rest goes on.
try {
    $rc = $null
    if ($skillRepo) { $rc = @((Join-Path $skillRepo 'method\checks\check_reviews.ps1')) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1 }
    if ($rc) { Say ((Child $rc @('-Root', $Root, '-Summary')) | Select-Object -Last 1) } else { Say 'no review report beside this skill (method/checks/check_reviews.ps1 of its repository): left out' }
    $fr = @((Join-Path $skillsDir 'feedback\scripts\read_feedback.ps1')) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($fr) { Say ((Child $fr @('-Root', $Root, '-Summary')) | Select-Object -Last 1) } else { Say 'no feedback reader beside this skill (the /feedback skill''s scripts/read_feedback.ps1): left out' }
} catch { Say ('the reviews could not be read: ' + $_.Exception.Message) }

# -- the spend record: one line a finished day; the log is read only when yesterday's line is not there yet -------
# The spend record of claude-code/tokens in this skill's own repository, never one of the folder read: run only
# when the open is made for that repository (the agent's repository is this skill's); missing there, one line.
try {
    $own = $false
    if ($skillRepo) {
        try { $own = ((Resolve-RealPath (Fwd $skillRepo).Replace('/', '\')).TrimEnd('\') -ieq (Resolve-RealPath $AgentRepo.Replace('/', '\')).TrimEnd('\')) } catch { $own = $false }
    }
    $sr = if ($skillRepo) { Join-Path $skillRepo 'claude-code\tokens\spend_record.ps1' } else { '' }
    if ($own -and -not (Test-Path -LiteralPath $sr)) { Head 'spend'; Say 'no spend record beside this skill (claude-code/tokens/spend_record.ps1 of its repository): left out' }
    elseif ($own) {
        Head 'spend'
        $log = (Fwd $skillRepo) + '/me/logs/spend-' + $env:COMPUTERNAME + '.log'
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
$all = $body + "`n" + ('method: {0} k bytes printed' -f $kb.ToString([Globalization.CultureInfo]::InvariantCulture))
try { [Console]::Out.Write($all + "`n"); [Console]::Out.Flush() } catch { Write-Output $all }
exit 0
