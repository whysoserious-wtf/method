<#
.SYNOPSIS
    passes.ps1 - every subagent a thread launched, with its time and its tokens, read off Claude Code's own
    transcripts (~/.claude/projects/<folder>/<session>.jsonl and their subagents/ folders), so that the timings are kept
    as the spending is. It is every user's. Writes
    target/passes.tsv and target/passes.json at the repository's root; page/project_view.ps1 reads the JSON.

.DESCRIPTION
    What a row holds: the date and time the pass ended, the project (the transcripts' top folder under
    ~/.claude/projects, its drive and "software-" dropped), the pass's name (the Agent call's description),
    the model asked for, the minutes it ran, the tokens it used (Claude Code's one number for the subagent:
    input, output and cache together), the tool calls it made; and, so that the Timeline and the Budget
    give the same prices, the four kinds and the dollars, read off the
    pass's own transcript (`<session>/subagents/agent-<task-id>.jsonl` beside the session that holds the
    notification), every assistant message counted once as usage.ps1 counts it and priced at the rates of
    rates.ps1, each by the message's own model, as a day is priced (a model the rates do not price
    costs 0, is named in `unpriced` and printed `rates: no rate for <id>, counted at $0`, the same line as usage.ps1's;
    never a family's first rate). A cache write is priced by its kind, as usage.ps1 does. A pass whose transcript is
    not on this machine keeps the one number and says `priced: false`.

    A machine without the transcripts (another user, another tool) gets an empty JSON with
    "transcripts": false, and the page says so. A transcript that cannot be opened (held by Claude Code) is skipped and
    counted in one line.

    Run: powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/tokens/passes.ps1 [-Last 20] [-Quiet] [-Root <repository>]
    -Root: the repository whose target/ is written; empty, the repository this script sits in, two folders up (a copy
    run from elsewhere, the VS Code extension's media/page/, passes it).
    -Out: the folder written in place of <Root>/target (project_view.ps1 passes its own); both read from the caller's
    folder. A row is `here` when the thread that launched the pass was opened in this repository, its worktrees
    included: the same names as usage.ps1 (its head says how a transcript folder is matched).
#>
param([int] $Last = 15, [switch] $Quiet, [string] $Root = '', [string] $Out = '')
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
. (Join-Path $PSScriptRoot 'rates.ps1')
if ($Root) { $root = (Resolve-Path -LiteralPath $Root).Path } else { $root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot) }
if ($Out) { $Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out) }
$projects = TranscriptsDir
if ($Out) { $dir = $Out } else { $dir = Join-Path $root 'target' }
if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
$tsv = Join-Path $dir 'passes.tsv'
$json = Join-Path $dir 'passes.json'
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

# The top folder of a transcript under the transcripts' folder (its project: ProjectOfTop, rates.ps1).
function TopOf([IO.FileInfo] $f) { return (($f.FullName.Substring($projects.Length).TrimStart('\', '/')) -split '[\\/]')[0] }
# This repository's transcript folders, as usage.ps1 names them.
function Sanitized([string] $p) { return ([regex]::Replace($p.TrimEnd('\', '/'), '[^A-Za-z0-9]', '-')).ToLowerInvariant() }
function HereNames([string] $repo) {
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

# The pass's own transcript: `<session>/subagents/agent-<task-id>.jsonl` beside the session file that holds the
# notification (a notification read in a subagent's own transcript: its siblings in the same subagents/ folder).
function TranscriptOf([IO.FileInfo] $f, [string] $id) {
    $p = Join-Path (Join-Path (Join-Path $f.DirectoryName $f.BaseName) 'subagents') ('agent-{0}.jsonl' -f $id)
    if (Test-Path -LiteralPath $p) { return $p }
    $p = Join-Path $f.DirectoryName ('agent-{0}.jsonl' -f $id)
    if ($f.Directory.Name -eq 'subagents' -and (Test-Path -LiteralPath $p)) { return $p }
    return $null
}

# The kinds and the dollars of one transcript, every message counted once (its last line holds its final usage, as
# usage.ps1 reads it), each priced at its own model's rate as a day is (CostOf: a model without a rate costs 0 and is
# named in $unpriced); $null when the file holds no usage or cannot be opened ($script:skipped counts it).
function PriceOf([string] $path) {
    $msgs = @{}
    $reader = OpenTranscript $path
    if ($null -eq $reader) { $script:skipped += (Split-Path -Leaf $path); return $null }
    try {
        while ($null -ne ($line = $reader.ReadLine())) {
            $u = UsageOf $line
            if ($null -eq $u) { continue }
            $id = [regex]::Match($line, '"id":"(msg_[A-Za-z0-9]+)"')
            $m = [regex]::Match($line, '"model":"([^"]+)"')
            $key = if ($id.Success) { $id.Groups[1].Value } else { 'line' + $msgs.Count }
            $model = if ($m.Success) { ModelKey $m.Groups[1].Value } else { '?' }
            $msgs[$key] = [pscustomobject]@{ Model = $model; Input = $u.Input; CacheWrite = $u.CacheWrite; CacheWrite5m = $u.CacheWrite5m; CacheRead = $u.CacheRead; Output = $u.Output }
        }
    } finally { $reader.Close() }
    if (-not $msgs.Count) { return $null }
    $s = [pscustomobject]@{ In = [int64]0; CacheWrite = [int64]0; CacheWrite5m = [int64]0; CacheRead = [int64]0; Out = [int64]0; Usd = [double]0 }
    foreach ($r in $msgs.Values) {
        $s.In += $r.Input; $s.CacheWrite += $r.CacheWrite; $s.CacheWrite5m += $r.CacheWrite5m; $s.CacheRead += $r.CacheRead; $s.Out += $r.Output
        $s.Usd += CostOf $r
    }
    return $s
}
function WhenOf([string] $s) { return ([DateTimeOffset]::Parse($s, $inv)).UtcDateTime }

$launches = New-Object System.Collections.Generic.List[object]
$rows = @{}
$order = New-Object System.Collections.Generic.List[string]
$skipped = @()
$have = Test-Path -LiteralPath $projects

if ($have) {
    foreach ($file in Get-ChildItem -LiteralPath $projects -Recurse -Filter '*.jsonl') {
        $project = ProjectOfTop (TopOf $file)
        $isHere = IsHere $file
        $reader = OpenTranscript $file.FullName
        if ($null -eq $reader) { $skipped += $file.Name; continue }
        try {
            while ($null -ne ($line = $reader.ReadLine())) {
                if ($line.Contains('"name":"Agent","input":{')) {
                    $m = [regex]::Match($line, '"name":"Agent","input":\{"description":"((?:[^"\\]|\\.)*)"(?:[^}]*?"model":"([a-z]+)")?')
                    $t = [regex]::Match($line, '"timestamp":"([^"]+)"')
                    if ($m.Success -and $t.Success) {
                        $launches.Add([pscustomobject]@{ When = (WhenOf $t.Groups[1].Value); Name = ($m.Groups[1].Value -replace '\\"', '"'); Model = $(if ($m.Groups[2].Success) { $m.Groups[2].Value } else { 'inherited' }) })
                    }
                    continue
                }
                if (-not $line.Contains('<task-notification>') -or -not $line.Contains('<usage>')) { continue }
                $id = [regex]::Match($line, '<task-id>([^<]+)</task-id>')
                if (-not $id.Success -or $rows.ContainsKey($id.Groups[1].Value)) { continue }
                $name = [regex]::Match($line, 'Agent \\"((?:[^"\\]|\\.)*?)\\" finished')
                if (-not $name.Success) { continue }
                $u = [regex]::Match($line, '<subagent_tokens>(\d+)</subagent_tokens><tool_uses>(\d+)</tool_uses><duration_ms>(\d+)</duration_ms>')
                $t = [regex]::Match($line, '"timestamp":"([^"]+)"')
                if (-not $u.Success -or -not $t.Success) { continue }
                $rows[$id.Groups[1].Value] = [pscustomobject]@{
                    When = (WhenOf $t.Groups[1].Value); Project = $project
                    Name = ($name.Groups[1].Value -replace '\\\\"', '"')
                    Minutes = [math]::Round([int64]$u.Groups[3].Value / 60000, 1)
                    Tokens = [int64]$u.Groups[1].Value; Tools = [int]$u.Groups[2].Value; Model = '?'
                    Transcript = (TranscriptOf $file $id.Groups[1].Value); Price = $null; Here = $isHere
                }
                $order.Add($id.Groups[1].Value)
            }
        } finally { $reader.Close() }
    }
}

# The model: the latest launch with the same name before the pass ended.
foreach ($id in $order) {
    $r = $rows[$id]
    $best = $null
    foreach ($l in $launches) {
        if ($l.Name -eq $r.Name -and $l.When -le $r.When -and ($null -eq $best -or $l.When -gt $best.When)) { $best = $l }
    }
    if ($best) { $r.Model = $best.Model }
    # The price: the pass's own transcript when this machine has it.
    if ($r.Transcript) { $r.Price = PriceOf $r.Transcript }
}

$sorted = @($order | ForEach-Object { $rows[$_] } | Sort-Object When)
$lines = @("ended`tproject`tpass`tmodel`tminutes`ttokens`ttool_calls`tin`tcache_write`tcache_read`tout`tusd`tcache_write_5m")
$items = @()
foreach ($r in $sorted) {
    $ended = $r.When.ToLocalTime().ToString('yyyy-MM-dd HH:mm', $inv)
    $p = $r.Price
    if ($p) { $six = @($p.In, $p.CacheWrite, $p.CacheRead, $p.Out, ([math]::Round($p.Usd, 2)).ToString($inv), $p.CacheWrite5m) } else { $six = @('', '', '', '', '', '') }
    $lines += ('{0}	{1}	{2}	{3}	{4}	{5}	{6}	{7}	{8}	{9}	{10}	{11}	{12}' -f $ended, $r.Project, $r.Name, $r.Model, $r.Minutes.ToString($inv), $r.Tokens, $r.Tools, $six[0], $six[1], $six[2], $six[3], $six[4], $six[5])
    $item = [ordered]@{ ended = $ended; project = $r.Project; pass = $r.Name; model = $r.Model; minutes = $r.Minutes; tokens = $r.Tokens; tool_calls = $r.Tools; here = [bool] $r.Here }
    if ($p) { $item.in = $p.In; $item.cache_write = $p.CacheWrite; $item.cache_write_5m = $p.CacheWrite5m; $item.cache_read = $p.CacheRead; $item.out = $p.Out; $item.usd = [math]::Round($p.Usd, 2) } else { $item.priced = $false }
    $items += $item
}
WriteWhole $tsv (($lines -join "`n") + "`n")

$total = [int64] 0; $mins = 0.0
$k4 = [ordered]@{ priced = 0; in = [int64]0; cache_write = [int64]0; cache_write_5m = [int64]0; cache_read = [int64]0; out = [int64]0; usd = 0.0 }
foreach ($r in $sorted) {
    $total += $r.Tokens; $mins += $r.Minutes
    if ($r.Price) { $k4.priced++; $k4.in += $r.Price.In; $k4.cache_write += $r.Price.CacheWrite; $k4.cache_write_5m += $r.Price.CacheWrite5m; $k4.cache_read += $r.Price.CacheRead; $k4.out += $r.Price.Out; $k4.usd += $r.Price.Usd }
}
$k4.usd = [math]::Round($k4.usd, 2)
$data = [ordered]@{
    generated   = (Get-Date).ToString('yyyy-MM-dd HH:mm', $inv)
    transcripts = [bool] $have
    rates_read  = $ratesRead
    unpriced    = @($unpriced.Keys | Sort-Object)
    skipped     = $skipped.Count
    rows        = $items
    totals      = [ordered]@{ passes = $sorted.Count; minutes = [math]::Round($mins, 1); tokens = $total; priced = $k4.priced; in = $k4.in; cache_write = $k4.cache_write; cache_write_5m = $k4.cache_write_5m; cache_read = $k4.cache_read; out = $k4.out; usd = $k4.usd }
}
WriteWhole $json (ConvertTo-Json -InputObject $data -Depth 5 -Compress)

# A model without a rate is never a silent zero: the same line as usage.ps1's, -Quiet or not; a transcript skipped too.
foreach ($k in ($unpriced.Keys | Sort-Object)) { Write-Host ('rates: no rate for {0}, counted at $0' -f $k) }
if ($skipped.Count) { Write-Host ('passes: {0} transcript(s) skipped, held by another process: {1}' -f $skipped.Count, ($skipped -join ', ')) }
if ($Quiet) { Write-Host ('passes: {0} rows, ${1} for the {2} priced -> {3}' -f $sorted.Count, $k4.usd.ToString('N0', $inv), $k4.priced, $json); exit 0 }
if (-not $have) { Write-Host "no transcripts here ($projects): an empty record -> $json"; exit 0 }
$sorted | Select-Object -Last $Last | Format-Table @{ n = 'ended'; e = { $_.When.ToLocalTime().ToString('MM-dd HH:mm', $inv) } }, Project, @{ n = 'pass'; e = { if ($_.Name.Length -gt 44) { $_.Name.Substring(0, 43) + '...' } else { $_.Name } } }, Model, Minutes, @{ n = 'kTokens'; e = { [math]::Round($_.Tokens / 1000) } }, Tools, @{ n = 'USD'; e = { if ($_.Price) { [math]::Round($_.Price.Usd, 2) } else { '-' } } } -AutoSize
Write-Host ('passes: {0} rows, {1} h {2} min of subagents, {3} M tokens; {4} priced from their own transcripts: ${5} at the API list prices -> {6}' -f $sorted.Count, [math]::Floor($mins / 60), [math]::Round($mins % 60), ([math]::Round($total / 1e6, 1)).ToString($inv), $k4.priced, $k4.usd.ToString('N0', $inv), $json)
exit 0
