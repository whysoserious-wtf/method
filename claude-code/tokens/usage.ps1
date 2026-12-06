<#
.SYNOPSIS
    usage.ps1 - the tokens every thread and subagent ate, read off Claude Code's transcripts
    (<the transcripts' folder>/<folder>/<session>.jsonl: every assistant message carries its usage), by day, by project
    and by model, priced at the API's list prices: how many tokens were eaten, at what pace, for which projects.
    Writes target/usage.tsv and target/usage.json at the
    repository's root; page/project_view.ps1 reads the JSON for the page's tokens block.

.DESCRIPTION
    The transcripts' folder: `$env:CLAUDE_CONFIG_DIR/projects` when the variable is set, else `~/.claude/projects`
    (TranscriptsDir, rates.ps1).

    A message is counted once (its last line in its transcript holds its final usage). Four kinds: input (fresh),
    cache written, cache read, output. "All" is their sum; the cost per kind differs, so the kinds are kept apart. A
    cache write is priced by its kind: the five-minute part a message names (`cache_write_5m`, inside
    `cache_write`, the total) at the five-minute rate, the rest at the hour's (CostOf, rates.ps1).
    The project is the transcripts' top folder, a worktree folded into its repository (ProjectOfTop, rates.ps1): a
    subagent counts for the project its thread was opened in.

    A message found in two transcripts (a session resumed copies its history) counts once, for the transcript of the
    thread it was written in: the one whose session id is the line's own `sessionId` (a thread's file is named after
    it, a pass's file sits under `<it>/subagents/`); when neither file says so, the first read is kept and the count of
    those is said in one line. A transcript that cannot be opened (Claude Code holding it) is skipped and counted in
    one line; it never stops the log.

    A machine without the transcripts gets an empty JSON with "transcripts": false, and the page says so.

    Run: powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/tokens/usage.ps1 [-Days 10] [-Quiet] [-Root <repository>]
    -Root: the repository whose target/ is written; empty, the repository this script sits in, two folders up (a copy
    run from elsewhere, the VS Code extension's media/page/, passes it).
    -Out: the folder written in place of <Root>/target (project_view.ps1 passes its own). Both read from the caller's
    folder.

    This project, not the whole account: Claude Code names a transcript folder after the path a session was opened in, every character but a
    letter or a digit made "-" (`D:\work\my-app` is `D--work-my-app`, its worktree
    `.claude\worktrees\x` adds `--claude-worktrees-x`). A row is `here` when its folder is the name of the
    repository's main checkout (the parent of git's common folder, so a worktree reads as its repository), of a
    worktree git lists, or begins with the main checkout's name and `--claude-worktrees-` or `--worktrees-` (a worktree
    already removed); case is ignored. The names come from this machine's paths, so a clone at another path on another
    machine matches its own transcripts there. `totals_here` sums those rows.

    The thread and its passes: a row is `pass` when its messages are a sub-agent's, read off
    its own transcript (`<session>/subagents/agent-<id>.jsonl`, every line `"isSidechain":true`); the rest is the thread's.
    A row is one day, project, model, here and pass.
#>
param([int] $Days = 10, [switch] $Quiet, [string] $Root = '', [string] $Out = '')
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture

# The API's list prices ($rates, $ratesRead), the model's key (ModelKey), the pricing of a row (CostOf), a line's usage
# (UsageOf), the transcripts' folder (TranscriptsDir): in rates.ps1 beside this script, shared with passes.ps1 so the
# two logs read and price alike.
. (Join-Path $PSScriptRoot 'rates.ps1')
# The paths given are read from the caller's folder.
if ($Root) { $root = (Resolve-Path -LiteralPath $Root).Path } else { $root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot) }
if ($Out) { $Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out) }
$projects = TranscriptsDir
if ($Out) { $dir = $Out } else { $dir = Join-Path $root 'target' }
if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
$tsv = Join-Path $dir 'usage.tsv'
$json = Join-Path $dir 'usage.json'
$utf8 = New-Object System.Text.UTF8Encoding($false)
# A file replaced whole (as page/project_view.ps1 does): `<file>.tmp-<pid>` beside it, then in its
# place in one step; a file held by another process tried again three times over about two seconds, then a stop.
function WriteWhole([string] $path, [string] $text) {
    $tmp = '{0}.tmp-{1}' -f $path, $PID
    [IO.File]::WriteAllText($tmp, $text, $utf8)
    for ($try = 1; $true; $try++) {
        try {
            if (Test-Path -LiteralPath $path) { [IO.File]::Replace($tmp, $path, [NullString]::Value) } else { Move-Item -LiteralPath $tmp -Destination $path -Force }
            return
        } catch {
            $ex = $_.Exception; if ($ex.InnerException) { $ex = $ex.InnerException }
            if ($try -gt 3 -or -not ($ex -is [IO.IOException] -or $ex -is [UnauthorizedAccessException])) {
                Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
                Write-Host ("{0} could not be replaced, tried {1} times over about two seconds (held by another process?): {2}" -f $path, $try, $ex.Message)
                exit 1
            }
            Start-Sleep -Milliseconds 650
        }
    }
}

function TopOf([IO.FileInfo] $f) { return (($f.FullName.Substring($projects.Length).TrimStart('\', '/')) -split '[\\/]')[0] }
# The folder names of this repository's transcripts, lower case: {names, prefixes} (see the head of this file).
function Sanitized([string] $p) { return ([regex]::Replace($p.TrimEnd('\', '/'), '[^A-Za-z0-9]', '-')).ToLowerInvariant() }
function HereNames([string] $repo) {
    # git's complaint on a folder that is no repository is not a stop here
    $ErrorActionPreference = 'Continue'
    $main = $repo
    $common = @(& git.exe -C $repo rev-parse --git-common-dir 2>$null) | Select-Object -First 1
    if ($LASTEXITCODE -eq 0 -and $common) {
        $c = [string] $common
        if (-not [IO.Path]::IsPathRooted($c)) { $c = Join-Path $repo $c }
        $c = [IO.Path]::GetFullPath($c)
        if ((Split-Path -Leaf $c) -eq '.git') { $main = Split-Path -Parent $c }
    }
    $names = @(Sanitized $main)
    foreach ($l in @(& git.exe -C $repo worktree list --porcelain 2>$null)) { if ("$l" -match '^worktree (.+)$') { $names += Sanitized ([IO.Path]::GetFullPath($Matches[1])) } }
    $names += Sanitized $repo
    $m = Sanitized $main
    return [pscustomobject]@{ names = @($names | Select-Object -Unique); prefixes = @(($m + '--claude-worktrees-'), ($m + '--worktrees-')) }
}
$here = HereNames $root
function IsHere([IO.FileInfo] $f) {
    $top = (TopOf $f).ToLowerInvariant()
    if ($here.names -contains $top) { return $true }
    foreach ($p in $here.prefixes) { if ($top.StartsWith($p)) { return $true } }
    return $false
}
# Whether a line was written in this transcript: its session id names the file (a thread's `<id>.jsonl`) or the
# folder its passes sit in (`<id>/subagents/`).
function WrittenIn([IO.FileInfo] $f, [string] $sid) {
    if (-not $sid) { return $false }
    if ($f.BaseName -eq $sid) { return $true }
    return ($f.FullName -match ('[\\/]' + [regex]::Escape($sid) + '[\\/]subagents[\\/]'))
}

$byId = @{}
$order = New-Object System.Collections.Generic.List[string]
$fileOf = @{}; $homeOf = @{}; $untold = @{}
$first = $null
$sessions = 0
$skipped = @()
$have = Test-Path -LiteralPath $projects
if ($have) {
    foreach ($file in Get-ChildItem -LiteralPath $projects -Recurse -Filter '*.jsonl') {
        $sessions++
        $project = ProjectOfTop (TopOf $file)
        $isHere = IsHere $file
        # a pass: Claude Code keeps a sub-agent's messages in its own transcript,
        # `<session>/subagents/agent-<id>.jsonl`, each line marked `"isSidechain":true`; the thread's file holds none
        $isPass = $file.FullName -match '[\\/]subagents[\\/][^\\/]+\.jsonl$'
        $reader = OpenTranscript $file.FullName
        if ($null -eq $reader) { $skipped += $file.Name; continue }
        try {
            while ($null -ne ($line = $reader.ReadLine())) {
                $u = UsageOf $line
                if ($null -eq $u) { continue }
                $t = [regex]::Match($line, '"timestamp":"([^"]+)"')
                $id = [regex]::Match($line, '"id":"(msg_[A-Za-z0-9]+)"')
                $m = [regex]::Match($line, '"model":"([^"]+)"')
                $sid = [regex]::Match($line, '"sessionId":"([^"]+)"')
                if (-not $t.Success) { continue }
                $when = ([DateTimeOffset]::Parse($t.Groups[1].Value, $inv)).LocalDateTime
                if ($null -eq $first -or $when -lt $first) { $first = $when }
                $key = if ($id.Success) { $id.Groups[1].Value } else { $file.Name + ':' + $t.Groups[1].Value }
                $row = [pscustomobject]@{
                    Day = $when.ToString('yyyy-MM-dd', $inv); Project = $project
                    Model = $(if ($m.Success) { ModelKey $m.Groups[1].Value } else { '?' })
                    Input = $u.Input; CacheWrite = $u.CacheWrite; CacheWrite5m = $u.CacheWrite5m
                    CacheRead = $u.CacheRead; Output = $u.Output; Cost = [double]0; Here = $isHere
                    Pass = ($isPass -or $line.Contains('"isSidechain":true'))
                    At = $when.ToString('yyyy-MM-dd HH:mm', $inv)
                }
                $isHome = WrittenIn $file $(if ($sid.Success) { $sid.Groups[1].Value } else { '' })
                if (-not $byId.ContainsKey($key)) {
                    $order.Add($key); $byId[$key] = $row; $fileOf[$key] = $file.FullName; $homeOf[$key] = $isHome
                    continue
                }
                # the same transcript again: its later line holds the final usage
                if ($fileOf[$key] -eq $file.FullName) { $byId[$key] = $row; continue }
                # another transcript: the one it was written in wins; neither said, the first read is kept
                if ($isHome -and -not $homeOf[$key]) { $byId[$key] = $row; $fileOf[$key] = $file.FullName; $homeOf[$key] = $true; $untold.Remove($key); continue }
                if (-not $isHome -and -not $homeOf[$key]) { $untold[$key] = $true }
            }
        } finally { $reader.Close() }
    }
}

$rows = @($order | ForEach-Object { $byId[$_] })
foreach ($r in $rows) { $r.Cost = CostOf $r }
$agg = @{}
foreach ($r in $rows) {
    $k = '{0}|{1}|{2}|{3}|{4}' -f $r.Day, $r.Project, $r.Model, $r.Here, $r.Pass
    if (-not $agg.ContainsKey($k)) { $agg[$k] = [pscustomobject]@{ Day = $r.Day; Project = $r.Project; Model = $r.Model; Here = $r.Here; Pass = $r.Pass; Messages = 0; Input = [int64]0; CacheWrite = [int64]0; CacheWrite5m = [int64]0; CacheRead = [int64]0; Output = [int64]0; Cost = [double]0 } }
    $a = $agg[$k]
    $a.Messages++; $a.Input += $r.Input; $a.CacheWrite += $r.CacheWrite; $a.CacheWrite5m += $r.CacheWrite5m; $a.CacheRead += $r.CacheRead; $a.Output += $r.Output; $a.Cost += $r.Cost
}
$lines = @("day`tproject`tmodel`tmessages`tinput`tcache_write`tcache_read`toutput`tcost_usd`there`tpass`tcache_write_5m")
$items = @()
function Totals { return [ordered]@{ messages = 0; input = [int64]0; cache_write = [int64]0; cache_write_5m = [int64]0; cache_read = [int64]0; output = [int64]0; all = [int64]0; cost_usd = 0.0 } }
$tot = Totals
$totHere = Totals
foreach ($a in ($agg.Values | Sort-Object Day, Project, Model, Here, Pass)) {
    $cost = [math]::Round($a.Cost, 2)
    $lines += ('{0}	{1}	{2}	{3}	{4}	{5}	{6}	{7}	{8}	{9}	{10}	{11}' -f $a.Day, $a.Project, $a.Model, $a.Messages, $a.Input, $a.CacheWrite, $a.CacheRead, $a.Output, $cost.ToString($inv), $a.Here.ToString().ToLowerInvariant(), $a.Pass.ToString().ToLowerInvariant(), $a.CacheWrite5m)
    $items += [ordered]@{ day = $a.Day; project = $a.Project; model = $a.Model; messages = $a.Messages; input = $a.Input; cache_write = $a.CacheWrite; cache_write_5m = $a.CacheWrite5m; cache_read = $a.CacheRead; output = $a.Output; cost_usd = $cost; here = [bool] $a.Here; pass = [bool] $a.Pass }
    $sums = @($tot); if ($a.Here) { $sums += $totHere }
    foreach ($t in $sums) { $t.messages += $a.Messages; $t.input += $a.Input; $t.cache_write += $a.CacheWrite; $t.cache_write_5m += $a.CacheWrite5m; $t.cache_read += $a.CacheRead; $t.output += $a.Output; $t.cost_usd += $a.Cost }
}
foreach ($t in @($tot, $totHere)) { $t.all = $t.input + $t.cache_write + $t.cache_read + $t.output; $t.cost_usd = [math]::Round($t.cost_usd, 2) }
WriteWhole $tsv (($lines -join "`n") + "`n")
# `minutes`: this project's messages by the minute they were written (local time)
# and by thread or pass, each [at, pass, messages, input, cache_write, cache_read, output, cost_usd]: the hour a row of
# `rows` cannot give (a row is a day), read by project_view.ps1 to cut the sessions at an hour's pause. Only the rows
# `here`; `rows` and the totals keep their meaning.
$byMin = @{}
foreach ($r in $rows) {
    if (-not $r.Here) { continue }
    $k = '{0}|{1}' -f $r.At, $r.Pass
    if (-not $byMin.ContainsKey($k)) { $byMin[$k] = [pscustomobject]@{ At = $r.At; Pass = [bool] $r.Pass; Messages = 0; Input = [int64]0; CacheWrite = [int64]0; CacheRead = [int64]0; Output = [int64]0; Cost = [double]0 } }
    $m = $byMin[$k]
    $m.Messages++; $m.Input += $r.Input; $m.CacheWrite += $r.CacheWrite; $m.CacheRead += $r.CacheRead; $m.Output += $r.Output; $m.Cost += $r.Cost
}
$minutes = @()
foreach ($m in ($byMin.Values | Sort-Object At, Pass)) { $minutes += , @($m.At, $m.Pass, $m.Messages, $m.Input, $m.CacheWrite, $m.CacheRead, $m.Output, [math]::Round($m.Cost, 6)) }

$dayList = @($rows | ForEach-Object { $_.Day } | Sort-Object -Unique)
$data = [ordered]@{
    generated   = (Get-Date).ToString('yyyy-MM-dd HH:mm', $inv)
    transcripts = [bool] $have
    since       = $(if ($first) { $first.ToString('yyyy-MM-dd', $inv) } else { $null })
    days        = $dayList.Count
    sessions    = $sessions
    skipped     = $skipped.Count
    untold      = $untold.Count
    rates_read  = $ratesRead
    rates       = $rates
    unpriced    = @($unpriced.Keys | Sort-Object)
    rows        = $items
    minutes     = $minutes
    totals      = $tot
    totals_here = $totHere
    here_names  = @($here.names).Count
}
WriteWhole $json (ConvertTo-Json -InputObject $data -Depth 6 -Compress)

# A model without a rate is never a silent zero: one warning line each, -Quiet or not; the same for a
# transcript skipped and for the messages whose transcript could not be told.
foreach ($k in ($unpriced.Keys | Sort-Object)) { Write-Host ('rates: no rate for {0}, counted at $0' -f $k) }
if ($skipped.Count) { Write-Host ('usage: {0} transcript(s) skipped, held by another process: {1}' -f $skipped.Count, ($skipped -join ', ')) }
if ($untold.Count) { Write-Host ('usage: {0} message(s) found in two transcripts, neither saying it was written there: the first read kept' -f $untold.Count) }
if ($Quiet) { Write-Host ('usage: {0} rows, this project {1} messages of {2} -> {3}' -f $items.Count, $totHere.messages, $tot.messages, $json); exit 0 }
if (-not $have) { Write-Host "no transcripts here ($projects): an empty record -> $json"; exit 0 }
function M([int64] $n) { [math]::Round($n / 1e6, 1).ToString($inv) }
function Usd([double] $n) { '$' + [math]::Round($n, 0).ToString('N0', $inv) }
Write-Host ('since {0}: {1} messages over {2} days, {3} sessions' -f $data.since, $tot.messages, $dayList.Count, $sessions)
Write-Host ('eaten (M tokens): input {0} - cache written {1} (5 min {2}) - cache read {3} - output {4} - all {5}' -f (M $tot.input), (M $tot.cache_write), (M $tot.cache_write_5m), (M $tot.cache_read), (M $tot.output), (M $tot.all))
Write-Host ('at the API list prices: {0} in all' -f (Usd $tot.cost_usd))
if ($totHere.messages) { Write-Host ('this project ({0}): {1} messages, {2} at the API list prices' -f (Split-Path -Leaf $root), $totHere.messages, (Usd $totHere.cost_usd)) }
else { Write-Host ('this project ({0}): no transcript of it on this machine' -f (Split-Path -Leaf $root)) }
Write-Host ''
foreach ($g in @('project', 'model')) {
    Write-Host ('by {0} (M tokens, USD):' -f $g)
    foreach ($grp in ($items | Group-Object { $_[$g] } | Sort-Object Name)) {
        $all = [int64]0; $out = [int64]0; $c = 0.0
        foreach ($x in $grp.Group) { $all += $x.input + $x.cache_write + $x.cache_read + $x.output; $out += $x.output; $c += $x.cost_usd }
        Write-Host ('  {0,-22} all {1,7} - output {2,5} - {3,8}' -f $grp.Name, (M $all), (M $out), (Usd $c))
    }
    Write-Host ''
}
Write-Host ('the last {0} days (M tokens, USD):' -f $Days)
foreach ($grp in ($items | Group-Object { $_.day } | Sort-Object Name | Select-Object -Last $Days)) {
    $all = [int64]0; $out = [int64]0; $c = 0.0; $n = 0
    foreach ($x in $grp.Group) { $all += $x.input + $x.cache_write + $x.cache_read + $x.output; $out += $x.output; $c += $x.cost_usd; $n += $x.messages }
    Write-Host ('  {0}  all {1,7} - output {2,5} - {3,8} - messages {4}' -f $grp.Name, (M $all), (M $out), (Usd $c), $n)
}
Write-Host ('-> {0}' -f $json)
exit 0
