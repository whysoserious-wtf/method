<#
.SYNOPSIS
    The project page: one JSON object read off this repository, poured into page/project_page.html.

.DESCRIPTION
    One page: the six steps of a part, what came last and what is next, the tokens and the passes, Next as the last
    section, What matters now (road.yaml's `now`) and "Read these first" as five lines, picked by the page's script
    from `documents`. The page reads one JSON object and knows nothing else;
    this script writes it. The keys, and where each comes from:

      project {name, line}          the road file's `name:`, else the repository's folder (the main checkout's for a
                                    worktree); start/README.md's (else kit/README.md's) first
                                    paragraph, its first sentence, when there is one
      generated, by, agent, public  now; the road file's `agent:` (the agent without it), twice; true with -Public
      branch                        git on this checkout (HEAD's; the branches in flight are read against it)
      pushed                        no commit ahead of the upstream (no fetch is made); null without an upstream
      warnings                      what could not be read, one line each, also printed: a row of the
                                    table, the review check, the token logs, a path outside the repository;
                                    once, a row still at `desk`, shown as `test`
      gate {state, at, seconds, steps[{name, state, seconds}], tests, note}
                                    target/gate.json, written by method/gate/verify.ps1; absent = null
      branches[{name, state, seconds, tests, decision, parts, since, minutes}]
                                    the agent/* branches in flight: not merged here, or
                                    just started in their worktree; their worktree's target/gate.json when it ran the
                                    gate, else "running" (`minutes` since the worktree was made), "waiting" with no
                                    worktree; `parts` are the status rows the branch's files fall under
      merges[{date, branch, line}]  the two latest merges of an agent branch over the whole history (a merge brought
                                    in from another machine counts), the first clause of each message
      road[{state, step, when, estimate, yours}], road_note, now[{line, since, verb, detail, time}]
                                    road.yaml; `now` "Your move", three at most, written by the agent by hand, never
                                    computed; `verb`, `detail` and `time` empty when not written
      pick {from, items[{file, why, look, answer, done, top, part}], total, left, left_out}
                                    the road file's `pick:`, ten at most in its order, each with its page's
                                    look; `done` read or ok, unchanged, no answer waiting; `top` a page answering him the
                                    pick does not name, listed first; null without the key; an entry outside the
                                    repository left out and named
      parts[{name, what, path, folder, lines, stage, edits, method, needs, steps{contract, readme, validation, desk,
             bench, locked}, files{contract, readme, validation}, marks{contract, readme, validation}, run{date, who,
             steps, verdict}, planned_marks, clauses, tests, hand, docs, unread, changed, code, stale, last[], next[]}]
                                    every row of status.yaml (a path is a file or a folder). `what`, `last` and
                                    `next` are the row's keys (`last` and `next` split on "; ", every clause);
                                    `needs` the first clause of `next` that names the owner; a step is 1 done, 0 to
                                    do, "-" when it does not apply; the three
                                    document steps come from the owner's mark in the review report: 1 ok, "half"
                                    read (or ok and changed since), "rework" to rework, 0 never read;
                                    desk 1 when the three are ok and `run` is there; `marks` the word of each
                                    document; `run` the last dated row of VALIDATION.md's run log, else null;
                                    `files` the three documents when they exist;
                                    `tests` the gate's count for the part (hooks: the cases, lists: the lint's
                                    checks), `hand` VALIDATION's H-steps, `clauses` the CONTRACT's **C-n.m**;
                                    `pages[{name, ten, files, looks, clauses, hand, run, owed}]` a part cut in
                                    pages: each folder of its specifications/ holding a CONTRACT.md, with its own
                                    three pages (PagesOf), and `clauses` and `hand` count the root's and every page's;
                                    `docs` and `unread` the documents under the row and those never read; `code` the
                                    day of the last commit under the path, `stale` when the row's `changed` is older;
                                    `waits[{doc, label, why}]` what of the part waits for the owner: a
                                    document never read or changed since his mark by its text: the card's "needs you"
                                    `quiet` "parked" or "not ours" (no stage, edits ask): its waits left
                                    empty, counted in no figure; `validation` the steps of its VALIDATION.md and what
                                    its run log says of each (ReadValidation), its `look` the side bar's run key and a
                                    step's `rerun` when its lines changed after its green run (MarkReruns); a wait
                                    has its `kind` (never, changed, reworked, promise, answer) and
                                    `first` (it answers him or changes a promise); `looks` each page's side-bar key;
                                    `yours {kind, doc, why, step, title, date}` the one next thing on
                                    Parts: pick, answer, again (a step failed, why "failed", or changed since its run,
                                    why "rerun", `date` its run's day), step or none; `family_word` the row's
                                    `family:`, `family {key, name, why}` the family it folds into, or null
      families[{key, name, why, members[]}]
                                    the parts folded into one row: guessed from the
                                    folder or the names' start, or the rows' own `family:` word (YoursOf, the families)
      summary {needs_you, rows_to_refresh, pages_waiting, parts_waiting, steps_owed, parts_owed, running, to_merge,
               pages_first, pages_rest}
                                    the parts with something in `waits`; the rows `stale`; the pages to read and their
                                    two groups; the steps owed; the passes running and the branches waiting
      documents {items[{name, state, date, change, mark, hour, since}], check {state, why}}
                                    each document as the review report judges it (its -Json data: the state by
                                    its text, `hour` and `since` the moment compared with, `promise` a clause
                                    changed, `answer` a note of his answered); the page judges none itself;
                                    the review check (this script's own: check_reviews.ps1 beside it, else
                                    method/checks/ of the repository it lives in; never one of the repository read),
                                    the locked rows; the agent's own folder left out (local/); `check.state` ok, missing
                                    or failed, the pages' looks "unknown" when not ok; a host's status bar reads
                                    `items`
      areas, areas_from, areas_note the areas' names in their order, `other` last; the file they were read from
                                    (`road.yaml`, `docs/road.yaml`) or "the default"; the lines of the key not read
      tree {<area>..., total, other_top[[folder, lines]]}, growth[{week, <area>..., total, delta, commits}]
                                    git: the tracked files' lines by area, other's five biggest folders; the
                                    first-parent numstat by week, a file counted only when the tree counts it
                                    (CountsLines); `areas` the kinds shown (a hidden one left out); the weeks start at the first that holds real lines
      code_pace {since, days, weeks, per_week, per_month}, target {date, lines, note, from, weeks}
                                    the means since that first week; the road file's `target:` as written, `weeks`
                                    from this week's Monday to its date; null without one
      not_ours {lines, paths[[path, lines]]}, hidden {from, kinds[[kind, lines]], paths[[path, lines]]}
                                    the lines under the rows with no stage and edits on ask, out of every kind; the
                                    kinds and paths the road file's page_hide_kinds / page_hide_paths take off the bar
      tokens {transcripts, read, since, days, sessions, rates_read, rates, unpriced, failed, totals, rows[[day,
              project, model, all, output, usd, here, pass]], passes[[ended, pass, model, minutes, tokens, in, out, usd,
              here]], passes_total, scoped, here_messages, figures {today, week, all: {usd, in, out, cache_read}, since},
              models[], sessions[{start, end, day, part, subject, from, passes, pass_usd, thread_usd, usd, messages,
              items[[as passes]]}]}
                                    the three figures, the models' fixed order, the
                                    sessions cut at an hour's pause off usage.json's `minutes` (null when it has none)
                                    `here` true for this repository's own rows, as usage.json says: the page's
                                    default; target/usage.json and target/passes.json read as they are, the page
                                    counting none itself; the counter beside the page, when there is one
                                    (claude-code/tokens/ from the root of the repository this script sits in), run
                                    first unless -NoTokens, its exit codes read; no usage.json = the block says so;
                                    `failed` the line saying the counter failed and of which day the figures are;
                                    `unpriced` the ids the two files name unpriced
      sources                       one line naming the above

    Areas: the project's own, the key `areas:` of road.yaml (else docs/road.yaml), each a
    name and its globs, the first match wins; without the key rust, front, docs, yaml, scripts; `other` last. Left out
    of every count: what git ignores, the worktrees, target/, node_modules/, dist/ and the lock files (areas.ps1).

    With -Public only, the placeholders of the data file -NamesFile names are applied to every string of the
    object (the `replace` pairs in order, ignoring case); then any `watch` word left anywhere stops the generation,
    the word and the file (or the key) named, nothing written. Without -Public the repository's words stay as they are.

.PARAMETER Json
    Write target/project_view.json and print its path.
.PARAMETER Html
    Write target/project_page.html: the template with its sample data replaced by the data. The default when
    neither switch is given.
.PARAMETER Public
    The copy for the site: `public` is true in the data, and the placeholders of -NamesFile replace the private
    names (a watched word left stops the generation). Nothing of local/ is on either copy.
.PARAMETER NamesFile
    A PowerShell data file holding `replace` (pairs, a name and what stands for it) and `watch` (the names that must
    not be left), read with -Public only. Empty (the default): no placeholder applies. Read from the caller's folder.
.PARAMETER NoTokens
    Do not run the token counter, even when one stands beside the page: read the last usage.json and passes.json
    when there are. The counter is looked for at claude-code/tokens/ from the root of the repository this script
    sits in (usage.ps1 and passes.ps1 there); without it the page shows the two files as they are.
.PARAMETER Open
    Open the page once written.
.PARAMETER Root
    The repository to read and to write target/ in. Empty (the default): the folder above this script's. Given
    when a copy of this script runs from elsewhere (a host's own copy of page/): the
    template, the stylesheet, the areas and the review check are still found beside the script (the check, else
    method/checks/ of the repository the script lives in), the token counter from the folder above the script's.
    Nothing of the repository read is run. Read from the caller's folder.
.PARAMETER Out
    The folder written in place of the repository's target/ (the JSON, the page, the two token files), so another
    repository's page is made without a file written into it. Empty (the default): <Root>/target. Read from the
    caller's folder, before the script moves into the repository.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File page/project_view.ps1 -Html -Open
    powershell -NoProfile -ExecutionPolicy Bypass -File page/project_view.ps1 -Json -Html -Public

.NOTES
    Windows PowerShell 5.1 compatible. Reads only; writes under target/. Exit 0, or 1 when a watched name is left.
#>
[CmdletBinding()]
param(
    [switch] $Json,
    [switch] $Html,
    [switch] $Public,
    [switch] $NoTokens,
    [switch] $Open,
    [string] $Root = '',
    [string] $Out = '',
    [string] $NamesFile = ''
)

$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
# The en and em dashes a run log joins step ids with, by their codes: the source stays ASCII.
$script:enDash = [string] [char] 0x2013
$script:emDash = [string] [char] 0x2014
# Every path given is read from the caller's folder, before the script moves into the repository it reads.
if ($Root) { $root = (Resolve-Path -LiteralPath $Root).Path } else { $root = Split-Path -Parent $PSScriptRoot }
if ($Out) { $Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out) }
$placeholdersFile = ''
if ($NamesFile) { $placeholdersFile = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($NamesFile) }
Set-Location $root
# .NET's own calls ([IO.File]) read a relative path from the process's folder: it follows the script's.
[Environment]::CurrentDirectory = $root
$utf8 = New-Object System.Text.UTF8Encoding($false)
# What the generator says went wrong, each a line of its output and a grey line of the Dashboard (`warnings`).
$script:warnings = @()
function Say([string] $line) { $script:warnings += $line; Write-Host $line }
# A path the repository's own files name (a row's `path`, a `pick:` entry, a page of the review report) is read only
# when it stays inside the repository: `..` or a drive leading out of it is left out by the caller, and named.
$rootFull = [IO.Path]::GetFullPath($root).TrimEnd('\', '/')
function Inside([string] $rel) {
    if (-not $rel) { return $false }
    try {
        if ([IO.Path]::IsPathRooted($rel)) { $full = [IO.Path]::GetFullPath($rel) } else { $full = [IO.Path]::GetFullPath((Join-Path $rootFull $rel)) }
    } catch { return $false }
    $full = $full.TrimEnd('\', '/')
    return ($full -eq $rootFull -or $full.StartsWith($rootFull + '\', [StringComparison]::OrdinalIgnoreCase))
}
# The agent's own folder, local/: what belongs to this copy and this machine (the guards' logs, the owner's list of
# repositories); no row in status.yaml, never on the page (the tree counts its lines).
$private = @('local/')
$placeholders = @{ replace = @(); watch = @() }
if ($placeholdersFile -and (Test-Path -LiteralPath $placeholdersFile -PathType Leaf)) { $placeholders = Import-PowerShellDataFile -LiteralPath $placeholdersFile }

# Git's output, read as UTF-8, with its paths unquoted (a tracked `mu.docx`, its first letter the micro sign, comes back as `"\302\265.docx"` under
# git's default core.quotepath, and Test-Path refuses the quote): every call passes `-c core.quotepath=off`, the
# console's decoding is UTF-8 for the call only.
function GitOut {
    param([string[]] $a)
    $prev = $null
    try { $prev = [Console]::OutputEncoding; [Console]::OutputEncoding = $utf8 } catch { $prev = $null }
    try { $out = & git.exe -c core.quotepath=off @a } finally { if ($prev) { try { [Console]::OutputEncoding = $prev } catch { } } }
    if ($LASTEXITCODE -ne 0) { return @() }
    return @($out)
}
# A path as git prints it: a C-quoted one (`"a \302\265.md"`, octal bytes of UTF-8) read back to its name.
function GitPath([string] $v) {
    $v = "$v".Trim()
    if (-not ($v.Length -ge 2 -and $v[0] -eq '"' -and $v[$v.Length - 1] -eq '"')) { return $v }
    $s = $v.Substring(1, $v.Length - 2)
    $bytes = New-Object System.Collections.Generic.List[byte]
    $esc = @{ 'n' = 10; 't' = 9; 'r' = 13; 'a' = 7; 'b' = 8; 'f' = 12; 'v' = 11; '"' = 34; '\' = 92 }
    $i = 0
    while ($i -lt $s.Length) {
        $c = $s[$i]
        if ($c -eq '\' -and $s.Substring($i + 1) -match '^([0-7]{3})') {
            $bytes.Add([byte] [Convert]::ToInt32($Matches[1], 8)); $i += 4; continue
        }
        if ($c -eq '\' -and $i + 1 -lt $s.Length -and $esc.ContainsKey([string] $s[$i + 1])) { $bytes.Add([byte] $esc[[string] $s[$i + 1]]); $i += 2; continue }
        foreach ($b in $utf8.GetBytes([string] $c)) { $bytes.Add($b) }
        $i++
    }
    return $utf8.GetString($bytes.ToArray())
}
function GitPaths { param([string[]] $a) return @(GitOut $a | ForEach-Object { GitPath $_ } | Where-Object { $_ }) }
function Unquote([string] $v) { $v = $v.Trim(); if ($v.Length -ge 2 -and $v[0] -eq '"' -and $v[-1] -eq '"') { return ($v.Substring(1, $v.Length - 2) -replace '\\"', '"') }; return $v }
function IsPrivate([string] $p) { foreach ($x in $private) { if ($p -eq $x -or ($x.EndsWith('/') -and $p.StartsWith($x))) { return $true } }; return $false }
function ReadJson([string] $path) {
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try { return (Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { return $null }
}
# A file replaced whole (two runs at once must not fail: a WriteAllText is refused on a file the other still holds): the text goes to `<file>.tmp-<pid>` beside it, then takes
# the file's place in one step, so nothing ever reads a half-written file; a file held by another process is tried
# again three times over about two seconds, then the script stops with its message.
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
# A row's clauses: split on "; ", every one (the page shows two and folds the rest behind "n more").
function Clauses([string] $s) { return @(($s -split ';\s+') | ForEach-Object { $_.Trim().TrimEnd('.') } | Where-Object { $_ }) }

# -- the areas -------------------------------------------------------------------------------------------------
# The project's own areas: the `areas:` key of its road file, else the default list, both in
# areas.ps1 beside this script with the globs left out of every count (ReadAreas, AreaOf, IsCounted).
. (Join-Path $PSScriptRoot 'areas.ps1')
# pictures, recordings, archives, office files, binaries, data dumps: never a line, in the tree and the weeks alike
# (CountsLines, areas.ps1)
$areaSet = ReadAreas $root
$areaDefs = CompileAreas $areaSet.list
$areas = @(@($areaDefs | ForEach-Object { $_.name }) + 'other')
$areaCache = @{}
function Area([string] $path) {
    if (-not $areaCache.ContainsKey($path)) { $areaCache[$path] = AreaOf $path $areaDefs }
    return $areaCache[$path]
}
function AreaMap { $m = [ordered]@{}; foreach ($a in $areas) { $m[$a] = 0 }; return $m }

# -- the project, git ------------------------------------------------------------------------------------------
# The project's name is its repository's folder: the main checkout's (the parent of git's common folder), so a
# worktree reads as its repository; else the folder read.
$name = Split-Path -Leaf $root
$common = [string] (GitOut @('rev-parse', '--git-common-dir') | Select-Object -First 1)
if ($common) {
    if (-not [IO.Path]::IsPathRooted($common)) { $common = Join-Path $root $common }
    $common = [IO.Path]::GetFullPath($common)
    if ((Split-Path -Leaf $common) -eq '.git') { $name = Split-Path -Leaf (Split-Path -Parent $common) }
}
# The name shown and the agent's name: the road file's keys `name:` and `agent:` (`road.yaml`, else `docs/road.yaml`);
# without them the folder's name above and the agent (one name everywhere).
$agent = 'the agent'
foreach ($rel in @('road.yaml', 'docs/road.yaml')) {
    if (-not (Test-Path -LiteralPath $rel -PathType Leaf)) { continue }
    $roadKeys = @(Get-Content -LiteralPath $rel -Encoding UTF8)
    $hitA = @($roadKeys | Where-Object { $_ -match '^agent:\s*\S' }) | Select-Object -First 1
    $hitN = @($roadKeys | Where-Object { $_ -match '^name:\s*\S' }) | Select-Object -First 1
    if ($hitN) { $name = Unquote (($hitN -replace '^name:\s*', '') -replace '\s+#.*$', '') }
    if ($hitA) { $agent = Unquote (($hitA -replace '^agent:\s*', '') -replace '\s+#.*$', '') }
    if ($hitA -or $hitN) { break }
}
$line = ''
$para = @()
$kitLines = @()
foreach ($k in 'start/README.md', 'kit/README.md') { if (-not $kitLines.Count -and (Test-Path -LiteralPath $k)) { $kitLines = @(Get-Content -LiteralPath $k -Encoding UTF8) } }
foreach ($l in $kitLines) {
    if ($l -match '^#' -or $l -match '^>' -or -not $l.Trim()) { if ($para.Count) { break }; continue }
    $para += $l.Trim()
}
if ($para.Count) { $line = (($para -join ' ') -split '(?<=\.)\s+')[0] }
$branch = (GitOut @('rev-parse', '--abbrev-ref', 'HEAD') | Select-Object -First 1)
$pushed = $null
foreach ($l in (GitOut @('status', '--porcelain=2', '--branch'))) {
    if ($l -match '^# branch\.ab \+(\d+) -(\d+)') { $pushed = ([int]$Matches[1] -eq 0) }
}

$gate = $null
$gateCounts = @{}
$g = ReadJson 'target/gate.json'
if ($g) {
    $steps = @()
    foreach ($s in @($g.steps)) { $steps += [ordered]@{ name = $s.name; state = $s.state; seconds = $s.seconds } }
    # `whole` false: only the checks of what changed ran (method/CONTRACT.md C-5.3); a record without the key is whole.
    $whole = -not ($g.PSObject.Properties['whole'] -and $g.whole -eq $false)
    $gate = [ordered]@{ state = $g.state; at = $g.at; seconds = $g.seconds; whole = $whole; steps = $steps }
    if (-not $whole) {
        $ranCount = @($g.steps | Where-Object { $_.state -ne 'skipped' }).Count
        $gate['note'] = ('not whole: {0} of {1} checks, those of what changed' -f $ranCount, @($g.steps).Count)
    }
    if ($g.tests) {
        $gate['tests'] = [string] $g.tests
        # "hooks <n> cases, settings <n> checks": the counts by their first word.
        foreach ($c in ([string] $g.tests -split ',\s*')) { if ($c -match '^(\S+)\s+(\d+)') { $gateCounts[$Matches[1]] = [int] $Matches[2] } }
    }
}
# Which part a count of the gate's tests line belongs to.
$countOf = @{ hooks = 'hooks'; lists = 'settings'; page = 'page' }

# -- the rows of status.yaml -----------------------------------------------------------------------------------
# A row is one line, `  <name>: { key: value, key: "a quoted value", ... }`, any indent, a dotted name, a comment after
# it. Its braces are read left to right, a quote ("..." with \" inside, '...' with '' inside) or a list ([...]) held whole,
# so a comma, a colon or a brace inside a value is the value's. A line that looks like a row and cannot be read is
# never dropped in silence: it is named, by its line, in the output and on the Dashboard ($tableOut), the page built.
function ReadFlow([string] $s) {
    $pairs = [ordered]@{}; $i = 0; $n = $s.Length
    while ($true) {
        while ($i -lt $n -and $s[$i] -match '\s') { $i++ }
        if ($i -ge $n) { return $null }
        if ($s[$i] -eq '}') { $i++; break }
        if ($s.Substring($i) -notmatch '^([\w.-]+)\s*:\s*') { return $null }
        $k = $Matches[1]; $i += $Matches[0].Length
        $sb = New-Object System.Text.StringBuilder; $quoted = $false; $depth = 0
        if ($i -lt $n -and ($s[$i] -eq '"' -or $s[$i] -eq "'")) {
            $q = $s[$i]; $i++; $closed = $false
            while ($i -lt $n) {
                $c = $s[$i]
                if ($q -eq '"' -and $c -eq '\' -and $i + 1 -lt $n) { [void] $sb.Append($s[$i + 1]); $i += 2; continue }
                if ($c -eq $q) { if ($q -eq "'" -and $i + 1 -lt $n -and $s[$i + 1] -eq "'") { [void] $sb.Append("'"); $i += 2; continue }; $i++; $closed = $true; break }
                [void] $sb.Append($c); $i++
            }
            if (-not $closed) { return $null }
            $quoted = $true
        }
        while ($i -lt $n) {
            $c = $s[$i]
            if ($depth -eq 0 -and ($c -eq ',' -or $c -eq '}')) { break }
            if ($c -eq '[') { $depth++ } elseif ($c -eq ']') { $depth-- }
            if (-not $quoted) { [void] $sb.Append($c) } elseif ($c -notmatch '\s') { return $null }
            $i++
        }
        if ($i -ge $n -or $depth -ne 0) { return $null }
        $v = $sb.ToString(); if (-not $quoted) { $v = $v.Trim() }
        $pairs[$k] = $v
        if ($s[$i] -eq ',') { $i++; continue }
        $i++; break
    }
    $rest = $s.Substring($i).Trim()
    if ($rest -and -not $rest.StartsWith('#')) { return $null }
    return $pairs
}
$rows = @()
$tableOut = @()
$statusLines = @()
if (Test-Path -LiteralPath 'status.yaml') { $statusLines = @(Get-Content -LiteralPath 'status.yaml' -Encoding UTF8) }
$ln = 0; $section = ''
foreach ($l in $statusLines) {
    $ln++
    if ($l -match '^\s*(#|$)') { continue }
    if ($l -match '^([^\s#][^:]*):') { $section = $Matches[1].Trim(); continue }
    if ($l -notmatch '^\s+([\w.-]+):\s*(.*)$') { if ($section -eq 'parts') { $tableOut += ('line {0}' -f $ln) }; continue }
    $rowName = $Matches[1]; $val = $Matches[2]
    # a row is a line in braces; under `parts:` a line not in braces is a row it cannot read
    if (-not $val.StartsWith('{')) { if ($section -eq 'parts') { $tableOut += ('line {0}' -f $ln) }; continue }
    $pairs = ReadFlow $val.Substring(1)
    if ($null -eq $pairs) { $tableOut += ('line {0}' -f $ln); continue }
    $row = [ordered]@{ name = $rowName; line = $ln }
    # No review column: the marks on the documents are the review state.
    # `family`: the row's own word for its family, a name or `none`; it wins over the guess
    foreach ($key in @('next', 'last', 'what', 'stage', 'edits', 'changed', 'path', 'method', 'family')) {
        $row[$key] = ''; if ($pairs.Contains($key)) { $row[$key] = [string] $pairs[$key] }
    }
    $row.path = ($row.path -replace '\\', '/').TrimEnd('/') -replace '^\./', ''
    # a path that leads out of the repository is never read: the row is left out, and named
    if ($row.path -and $row.path -ne '-' -and -not (Inside $row.path)) { $tableOut += ('line {0} (its path {1} is outside the repository)' -f $ln, $row.path); continue }
    $rows += $row
}
if ($tableOut.Count) { Say ('{0} of the table could not be read: {1}' -f $(if ($tableOut.Count -eq 1) { '1 row' } else { '{0} rows' -f $tableOut.Count }), ($tableOut -join ', ')) }
# The stage once named `desk` is `test`: a table not ported yet is shown in the test group, and said once.
$oldStage = @($rows | Where-Object { $_.stage -eq 'desk' })
if ($oldStage.Count) { foreach ($oldRow in $oldStage) { $oldRow.stage = 'test' }; Say 'stage "desk" is now "test"' }
# Code that is not the project's own: a row with no stage and edits on ask (a vendor's drivers, generated code,
# another person's drop), as the method writes it. Its files leave every kind and are counted apart.
$notOursPaths = @($rows | Where-Object { ($_.stage -eq '' -or $_.stage -eq '-') -and $_.edits -eq 'ask' -and $_.path -and $_.path -ne '-' } | ForEach-Object { ($_.path -replace '\\', '/').TrimEnd('/') })
# The row a path falls under: the longest row path equal to it or above it, else none.
function RowOf([string] $p) {
    $best = $null; $len = -1
    foreach ($r in $rows) {
        if (($p -eq $r.path -or $p.StartsWith($r.path + '/')) -and $r.path.Length -gt $len) { $best = $r; $len = $r.path.Length }
    }
    return $best
}

# -- the branches ----------------------------------------------------------------------------------------------
$worktrees = @{}
$wtPath = ''
foreach ($l in (GitOut @('worktree', 'list', '--porcelain'))) {
    if ($l -match '^worktree (.+)$') { $wtPath = $Matches[1] }
    elseif ($l -match '^branch refs/heads/(.+)$') { $worktrees[$Matches[1]] = $wtPath }
}
$branches = @()
# In flight: an agent/* branch not merged into this branch. A branch whose tip is a commit of
# this branch's own line (its first parents) has no commit of its own yet: a pass just started, in flight while its
# worktree is there; a tip reachable otherwise is merged, and leaves the list, its worktree left over or not.
$mergedSet = @{}; foreach ($m in (GitOut @('branch', '--merged', 'HEAD', '--format=%(refname:short)', '--list', 'agent/*'))) { $mergedSet["$m".Trim()] = $true }
$lineSet = $null
foreach ($b in (GitOut @('for-each-ref', '--format=%(refname:short)', 'refs/heads/agent/'))) {
    $hasTree = $worktrees.ContainsKey($b)
    if ($mergedSet.ContainsKey($b)) {
        if (-not $hasTree) { continue }
        if ($null -eq $lineSet) { $lineSet = @{}; foreach ($c in (GitOut @('rev-list', '--first-parent', 'HEAD'))) { $lineSet["$c"] = $true } }
        $tip = [string] (GitOut @('rev-parse', $b) | Select-Object -First 1)
        if (-not $lineSet.ContainsKey($tip)) { continue }
    }
    $state = 'running'; $seconds = $null; $tests = ''; $minutes = $null
    $bg = $null
    if ($hasTree) {
        $bg = ReadJson (Join-Path $worktrees[$b] 'target/gate.json')
        try { $minutes = [int] ((Get-Date) - (Get-Item -LiteralPath $worktrees[$b]).CreationTime).TotalMinutes } catch { $minutes = $null }
    } else { $state = 'waiting' }
    if ($bg) { $state = $bg.state; $seconds = $bg.seconds; if ($bg.tests) { $tests = [string] $bg.tests } }
    $parts = @()
    # against the branch read (HEAD), whatever its name: main, master, dev
    foreach ($f in (GitPaths @('diff', '--name-only', ('HEAD...' + $b)))) {
        $r = RowOf $f
        if ($r -and $parts -notcontains $r.name) { $parts += $r.name }
    }
    $subject = (GitOut @('log', '-1', '--format=%s', $b)) | Select-Object -First 1
    $decision = ''
    if ($subject -match '\(D(\d+)') { $decision = 'D' + $Matches[1] }
    $since = (GitOut @('log', '--format=%ad', '--date=short', ('HEAD..' + $b))) | Select-Object -Last 1
    $branches += [ordered]@{ name = $b; state = $state; seconds = $seconds; tests = $tests; decision = $decision; parts = $parts; since = $since; minutes = $minutes }
}
# The last merges of an agent branch: every merge reachable from here, not only this branch's own line,
# so a pass merged on another machine and brought in by a "merge origin/main" is one; the two latest, each its day, the
# branch and the first clause of its message.
$merges = @()
foreach ($l in (GitOut @('log', '--merges', '--date=short', '--format=%cd|%s', '-n', '400'))) {
    if ($merges.Count -ge 2) { break }
    if ("$l" -notmatch '^(\d{4}-\d{2}-\d{2})\|(.*)$') { continue }
    $md = $Matches[1]; $subject = $Matches[2]
    if ($subject -notmatch "(?i)^merge (?:branch |remote-tracking branch )?'?(?:origin/)?(agent/[\w./-]+?)'?(?:\s+into\s+\S+)?(?::\s*(.*))?$") { continue }
    $mb = $Matches[1]; $words = "$($Matches[2])".Trim()
    $first = (($words -split '\s*[;(]\s*|,\s+')[0]).Trim().TrimEnd('.', ':')
    if (-not $first) { $first = $mb }
    $merges += [ordered]@{ date = $md; branch = $mb; line = $first }
}

# -- the road --------------------------------------------------------------------------------------------------
$road = @(); $roadNote = ''; $planned = @{}; $now = @()
if (Test-Path -LiteralPath 'road.yaml') {
    $step = $null; $section = ''
    foreach ($l in (Get-Content -LiteralPath 'road.yaml' -Encoding UTF8)) {
        if ($l -match '^\s*#' -or $l -match '^\s*$') { continue }
        if ($l -match '^note:\s*(.*)$') { $roadNote = Unquote $Matches[1]; continue }
        # `now:` at most three `- { line: "...", since: <date> }`, the agent's own words, read as written
        if ($l -match '^(\w+):') { $section = $Matches[1]; $step = $null; continue }
        if ($section -eq 'now') {
            if ($l -match '^\s*-\s*\{(.*)\}\s*$' -and $now.Count -lt 3) {
                # `line`, `since`, and optionally `verb` (Read, Merge, Walk, Decide, or any
                # word), `detail` (a second line) and `time` (the word on the right); a value quoted or bare, read left to
                # right so a key inside a quoted value is never taken for one
                $item = [ordered]@{ line = ''; since = ''; verb = ''; detail = ''; time = '' }
                foreach ($m in [regex]::Matches($Matches[1], '(?:^|,)\s*([\w-]+):\s*("(?:[^"\\]|\\.)*"|[^,]*)')) {
                    $k = $m.Groups[1].Value; $val = $m.Groups[2].Value.Trim()
                    if ($val.StartsWith('"')) { $val = $val.Substring(1, $val.Length - 2) -replace '\\"', '"' }
                    if ($item.Contains($k)) { $item[$k] = $val }
                }
                if ($item.since -notmatch '^\d{4}-\d{2}-\d{2}') { $item.since = '' } else { $item.since = $item.since.Substring(0, 10) }
                if ($item.line) { $now += $item }
            }
            continue
        }
        if ($l -match '^\s*-\s*state:\s*(\S+)') { $step = [ordered]@{ state = $Matches[1]; step = ''; when = ''; estimate = '' }; $road += $step; continue }
        if ($step -and $l -match '^\s+marks:\s*\{(.*)\}') {
            foreach ($mm in [regex]::Matches($Matches[1], '(\w[\w-]*):\s*\[([^\]]*)\]')) {
                $part = $mm.Groups[1].Value
                if (-not $planned.ContainsKey($part)) { $planned[$part] = @() }
                foreach ($k in ($mm.Groups[2].Value -split ',')) { if ($k.Trim()) { $planned[$part] += $k.Trim() } }
            }
            continue
        }
        if ($step -and $l -match '^\s+(\w+):\s*(.*)$') { $step[$Matches[1]] = Unquote $Matches[2] }
    }
}
# `pick:` (five to ten documents is enough): the pages worth his read now, in the
# order to take them, `- { file, why }`, written by the agent by hand, never computed. Read off the first road file that
# carries the key (`road.yaml`, else `docs/road.yaml`); $null without the key, so the page keeps its one line (C-5.4).
# An entry whose file does not exist, one under the agent's own folder, one named twice, or one beyond the tenth is left
# out and named in one line of the generator's output.
$pickRaw = @(); $pickFrom = ''; $pickOut = @()
foreach ($rel in @('road.yaml', 'docs/road.yaml')) {
    if (-not (Test-Path -LiteralPath $rel -PathType Leaf)) { continue }
    $in = $false; $found = $false; $list = @()
    foreach ($l in (Get-Content -LiteralPath $rel -Encoding UTF8)) {
        if ($l -match '^\s*#' -or -not $l.Trim()) { continue }
        if ($l -match '^([\w-]+):') { $in = ($Matches[1] -eq 'pick'); if ($in) { $found = $true }; continue }
        if (-not $in -or $l -notmatch '^\s*-\s*\{(.*)\}\s*(#.*)?$') { continue }
        $e = [ordered]@{ file = ''; why = '' }
        foreach ($m in [regex]::Matches($Matches[1], '(?:^|,)\s*([\w-]+):\s*("(?:[^"\\]|\\.)*"|[^,]*)')) {
            $k = $m.Groups[1].Value; $val = $m.Groups[2].Value.Trim()
            if ($val.StartsWith('"')) { $val = $val.Substring(1, $val.Length - 2) -replace '\\"', '"' }
            if ($e.Contains($k)) { $e[$k] = $val }
        }
        $e.file = ($e.file -replace '\\', '/') -replace '^\./', ''
        if ($e.file) { $list += $e }
    }
    if ($found) { $pickRaw = @($list); $pickFrom = $rel; break }
}
# One `{ key: value, ... }` of the road file, its values quoted or bare, read left to right (a key inside a quoted value
# is never taken for one): the keys asked, each '' when not written.
function FlowItem([string] $inner, [string[]] $keys) {
    $e = [ordered]@{}; foreach ($k in $keys) { $e[$k] = '' }
    foreach ($m in [regex]::Matches($inner, '(?:^|,)\s*([\w-]+):\s*("(?:[^"\\]|\\.)*"|[^,]*)')) {
        $k = $m.Groups[1].Value; $val = $m.Groups[2].Value.Trim()
        if ($val.StartsWith('"')) { $val = $val.Substring(1, $val.Length - 2) -replace '\\"', '"' }
        if ($e.Contains($k)) { $e[$k] = $val }
    }
    return $e
}
# `target:` (C-7.5): the agent's own target for the code chart, `{ date, lines, note }`, written by
# hand, never computed; $null without the key or when its date or its lines cannot be read (named in the output).
# `sessions:` (C-8.3): the subject of a session of work, `- { at: "<day> <hour>", name }`, `at` a day and
# an hour inside the session. Both read off the first road file that has them (`road.yaml`, else `docs/road.yaml`).
$target = $null; $sessionNames = @()
foreach ($rel in @('road.yaml', 'docs/road.yaml')) {
    if (-not (Test-Path -LiteralPath $rel -PathType Leaf)) { continue }
    $in = ''; $gotT = $false; $gotS = $false; $names = @()
    foreach ($l in (Get-Content -LiteralPath $rel -Encoding UTF8)) {
        if ($l -match '^\s*#' -or -not $l.Trim()) { continue }
        if ($l -match '^target:\s*\{(.*)\}\s*(#.*)?$' -and -not $target) {
            $gotT = $true; $t = FlowItem $Matches[1] @('date', 'lines', 'note')
            if ($t.date -match '^\d{4}-\d{2}-\d{2}$' -and $t.lines -match '^\d+$') { $target = [ordered]@{ date = $t.date; lines = [int64] $t.lines; note = $t.note; from = $rel } }
            else { Write-Host ('target: {0}''s target: not read (a date yyyy-mm-dd and a number of lines are needed): {1}' -f $rel, $l.Trim()) }
            $in = ''; continue
        }
        if ($l -match '^([\w-]+):') { $in = $Matches[1]; if ($in -eq 'sessions') { $gotS = $true }; continue }
        if ($in -ne 'sessions' -or $l -notmatch '^\s*-\s*\{(.*)\}\s*(#.*)?$') { continue }
        $s = FlowItem $Matches[1] @('at', 'name')
        if ($s.at -match '^(\d{4}-\d{2}-\d{2})[ T](\d{1,2})' -and $s.name) { $names += [ordered]@{ day = $Matches[1]; hour = [int] $Matches[2]; name = $s.name } }
        else { Write-Host ('sessions: {0}: an entry not read (at: "yyyy-mm-dd hh" and a name are needed): {1}' -f $rel, $l.Trim()) }
    }
    if ($gotS -and -not $sessionNames.Count) { $sessionNames = @($names) }
    if ($gotT -or $gotS) { break }
}

# -- the documents ---------------------------------------------------------------------------------------------
# The method's review report is the one judge of what waits for his read (the method's contract, the review report):
# the page runs it, asked for its data (-Json, one entry a file), and shows its verdicts; it judges no page itself.
# The generator never runs a script of the repository it reads: the review check is its own, `check_reviews.ps1`
# beside this script (a host's copy of page/ carries one), else method/checks/check_reviews.ps1 of the
# repository this script lives in; a check found under the repository read when that repository is not this script's
# own is never taken. The check is pointed at the repository read with -Root.
# Without a check, or when it fails, the page says so and the pages' states are unknown: never "nothing to read".
$docItems = @()
$docState = @{}
$report = $null
$review = [ordered]@{ state = 'ok'; why = '' }
$ownRepo = Split-Path -Parent $PSScriptRoot
$reviewCheck = @((Join-Path $PSScriptRoot 'check_reviews.ps1'), (Join-Path $ownRepo 'method\checks\check_reviews.ps1')) | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
$scriptInRoot = Inside $PSScriptRoot
if ($reviewCheck -and -not $scriptInRoot -and (Inside $reviewCheck)) { $reviewCheck = $null }
$gitDir = [string] (GitOut @('rev-parse', '--absolute-git-dir') | Select-Object -First 1)
if (-not $reviewCheck) { $review.state = 'missing'; $review.why = 'the review check is not here (check_reviews.ps1 beside the generator, or method/checks/ of its repository): the pages'' states are unknown' }
elseif (-not $gitDir) { $review.state = 'failed'; $review.why = 'the review check could not run: the folder read is no git repository; the pages'' states are unknown' }
else {
    # the check writes UTF-8 when its output is read by a program (a non-ASCII path kept): read it so
    $prev = $null; $rvOut = @(); $rvCode = 0
    try { $prev = [Console]::OutputEncoding; [Console]::OutputEncoding = $utf8 } catch { $prev = $null }
    try {
        $rvOut = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $reviewCheck -Root $rootFull -Json | ForEach-Object { "$_" })
        $rvCode = $LASTEXITCODE
    } finally {
        if ($prev) { try { [Console]::OutputEncoding = $prev } catch { } }
    }
    $rvLine = @($rvOut | Where-Object { "$_".TrimStart().StartsWith('{') }) | Select-Object -Last 1
    if ($rvLine) { try { $report = ConvertFrom-Json -InputObject $rvLine } catch { $report = $null } }
    if ($rvCode -ne 0 -or -not $report -or -not ("$($report.summary)" -match '^reviews: ') -or $null -eq $report.PSObject.Properties['files']) {
        $last = @($rvOut | Where-Object { "$_".Trim() }) | Select-Object -Last 1
        $review.state = 'failed'; $review.why = ('the review check failed (exit {0}{1}): the pages'' states are unknown' -f $rvCode, $(if ($last) { ', "' + "$last".Trim() + '"' } else { '' }))
        $report = $null
    }
}
if ($review.state -ne 'ok') { Say $review.why }
# Each entry of the report shown as the page's item: its state by its text (never, reviewed, changed, none for no
# line), the owner's mark, the day and hour of his mark the text was compared with (`since` hour or day, `hour` when
# the reader's record gave one), the day of the last change, `promise` when a clause of a contract changed, `answer`
# when the report says the page answers a note of his.
$reportOut = @()
foreach ($f in @($(if ($report) { $report.files } else { @() }))) {
    $file = [string] $f.file
    if (-not $file) { continue }
    if (-not (Inside $file)) { $reportOut += $file; continue }
    $item = [ordered]@{ name = $file; state = 'none' }
    if ($f.mark -and $f.mark -ne '-') { $item['mark'] = [string] $f.mark }
    switch ([string] $f.text) {
        'never reviewed' { $item.state = 'never' }
        'reviewed' { $item.state = 'reviewed'; $item['date'] = [string] $f.date }
        'changed since' { $item.state = 'changed'; $item['date'] = [string] $f.date; $item['change'] = [string] $f.change }
    }
    if ($item.Contains('date') -and $f.since -eq 'hour' -and "$($f.hour)".Length -ge 16) { $item['hour'] = "$($f.hour)".Substring(11, 5) }
    if ($item.Contains('date') -and $f.base -and $f.since) { $item['since'] = [string] $f.since }
    if ($f.clauses -and (@($f.clauses.added).Count + @($f.clauses.removed).Count + @($f.clauses.reworded).Count)) { $item['promise'] = $true }
    if ($f.answered -and -not (IsPrivate $file)) { $item['answer'] = $true }
    $docState[$file] = $item
    if (-not (IsPrivate $file)) { $docItems += $item }
}
if ($reportOut.Count) { Say ('the review report names {0} page(s) outside the repository, never read: {1}' -f $reportOut.Count, ($reportOut -join ', ')) }

# A validation page as it stood on the day of a run (the steps to run again, below): the last commit of the branch's
# own line at or before a moment, and the files as they stood at commits.
$baseAt = @{}
$script:lineCommits = $null
# The last commit of this branch's own line (its first parents) at or before a moment: the line read once with its
# commit times, so a hundred marks cost one git call, not a rev-list each.
function BaseCommit([string] $before) {
    if (-not $baseAt.ContainsKey($before)) {
        if ($null -eq $script:lineCommits) {
            $script:lineCommits = @(GitOut @('log', '--first-parent', '--format=%H %ct', 'HEAD') | ForEach-Object { $p = "$_" -split ' '; , @($p[0], [int64] $p[1]) })
        }
        $limit = $null
        try { $limit = ([DateTimeOffset]::Parse($before, [Globalization.CultureInfo]::InvariantCulture)).ToUnixTimeSeconds() } catch { $limit = $null }
        $hit = ''
        if ($null -ne $limit) { foreach ($c in $script:lineCommits) { if ($c[1] -le $limit) { $hit = [string] $c[0]; break } } }
        $baseAt[$before] = $hit
    }
    return $baseAt[$before]
}
# Files as they stood at commits, `<commit>:<path>` each, fetched in one git call (cat-file --batch) and kept: the
# lines of each, $null for one git does not have.
$blobs = @{}
function ShowMany([string[]] $specs) {
    $want = @($specs | Where-Object { $_ -and -not $blobs.ContainsKey($_) } | Select-Object -Unique)
    if (-not $want.Count) { return }
    $OutputEncoding = $utf8
    $prev = $null
    try { $prev = [Console]::OutputEncoding; [Console]::OutputEncoding = $utf8 } catch { $prev = $null }
    # a first line of no object: Windows PowerShell may put a byte order mark before what it pipes, which spoils the
    # first name sent (git then says it is missing)
    try { $out = @(@('-') + $want | & git.exe -c core.quotepath=off cat-file --batch) } finally { if ($prev) { try { [Console]::OutputEncoding = $prev } catch { } } }
    $k = -1; $cur = $null
    $flush = { if ($k -ge 0 -and $null -ne $cur) { if ($cur.Count -and $cur[$cur.Count - 1] -eq '') { $cur.RemoveAt($cur.Count - 1) }; $blobs[$want[$k]] = $cur.ToArray() } }
    foreach ($l in $out) {
        if ($k + 1 -lt $want.Count -and ("$l" -match '^[0-9a-f]{40,64} blob \d+$' -or "$l" -ceq ($want[$k + 1] + ' missing'))) {
            . $flush
            $k++
            if ("$l" -match ' missing$') { $blobs[$want[$k]] = $null; $cur = $null } else { $cur = New-Object System.Collections.Generic.List[string] }
            continue
        }
        if ($null -ne $cur) { $cur.Add("$l") }
    }
    . $flush
}
function Shown([string] $spec) {
    if (-not $blobs.ContainsKey($spec)) { ShowMany @($spec) }
    if ($null -eq $blobs[$spec]) { return @() }
    return @($blobs[$spec])
}
foreach ($r in $rows) {
    if ($r.edits -eq 'locked' -and $r.path -match '\.md$' -and $docState.ContainsKey($r.path)) { $docState[$r.path].state = 'locked' }
}
# `check`: {state: ok, missing or failed, why}: whether the review check ran; the page says why it did not
$documents = [ordered]@{ items = $docItems; check = $review }
$docsOfRow = @{}
foreach ($d in $docItems) {
    $r = RowOf $d.name
    if (-not $r) { continue }
    if (-not $docsOfRow.ContainsKey($r.name)) { $docsOfRow[$r.name] = @() }
    $docsOfRow[$r.name] += $d
}
# A page's look in the side bar's words (a reader's LOOKS): ok, read, changed, never, rework, reworked, none.
# Without the review check a page's state is not known: "unknown", never "never read".
function LookOf([string] $f) {
    if ($f -and $review.state -ne 'ok') { return 'unknown' }
    if (-not $f -or -not $docState.ContainsKey($f)) { return 'none' }
    $d = $docState[$f]
    $mk = ''; if ($d.Contains('mark')) { $mk = $d['mark'] }
    if ($d.state -eq 'never') { return 'never' }
    if ($d.state -eq 'changed') { if ($mk -eq 'to rework') { return 'reworked' }; return 'changed' }
    if ($d.state -in 'reviewed', 'locked') { if ($mk -eq 'ok') { return 'ok' }; if ($mk -eq 'to rework') { return 'rework' }; return 'read' }
    return 'none'
}
# A row that stays quiet (C-6.6): parked, or not the project's own (no stage, edits on ask).
function QuietOf($r) {
    if (-not $r) { return '' }
    if ($r.stage -eq 'parked') { return 'parked' }
    if (($r.stage -eq '' -or $r.stage -eq '-') -and $r.edits -eq 'ask') { return 'not ours' }
    return ''
}
# The pick, as the page draws it: each entry with its page's look; done when he marked it read or ok, it is unchanged
# since and no answer of the agent waits in it; on top, a page holding an answer to a note of his that the pick does not
# name (`top`). Ten entries at most; the ones left out are named in one line of the output.
$pick = $null
if ($pickFrom) {
    $items = @(); $named = @{}
    foreach ($e in $pickRaw) {
        $f = $e.file
        if (-not (Inside $f)) { $pickOut += ('{0} (outside the repository, never read)' -f $f); continue }
        if ($named.ContainsKey($f)) { $pickOut += ('{0} (named twice)' -f $f); continue }
        if (IsPrivate $f) { $pickOut += ('{0} (the agent''s own folder, never on the page)' -f $f); continue }
        if (-not (Test-Path -LiteralPath (Join-Path $root $f) -PathType Leaf)) { $pickOut += ('{0} (no such file)' -f $f); continue }
        if ($items.Count -ge 10) { $pickOut += ('{0} (beyond the tenth)' -f $f); continue }
        $named[$f] = $true
        $look = LookOf $f
        $answer = $docState.ContainsKey($f) -and $docState[$f].Contains('answer')
        $r = RowOf $f
        $items += [ordered]@{ file = $f; why = $e.why; look = $look; answer = [bool] $answer; done = (($look -in 'ok', 'read') -and -not $answer); top = $false; part = $(if ($r) { $r.name } else { '' }) }
    }
    $top = @()
    foreach ($d in @($docItems | Where-Object { $_.Contains('answer') -and -not $named.ContainsKey($_.name) } | Sort-Object -Property name)) {
        $r = RowOf $d.name
        if (QuietOf $r) { continue }
        $top += [ordered]@{ file = $d.name; why = 'answers your note, waits for your word'; look = (LookOf $d.name); answer = $true; done = $false; top = $true; part = $(if ($r) { $r.name } else { '' }) }
    }
    $all = @($top) + @($items)
    $pick = [ordered]@{ from = $pickFrom; items = $all; total = $all.Count; left = @($all | Where-Object { -not $_.done }).Count; left_out = $pickOut }
    if ($pickOut.Count) { Write-Host ('pick: left out of {0}: {1}' -f $pickFrom, ($pickOut -join ', ')) }
    if (@($pickOut | Where-Object { $_ -match '\(outside the repository' }).Count) { $script:warnings += ('pick: an entry outside the repository left out: {0}' -f (@($pickOut | Where-Object { $_ -match '\(outside the repository' }) -join ', ')) }
}

# -- the parts -------------------------------------------------------------------------------------------------
# The tracked files (git's list: what it ignores is never counted), the worktrees, build folders and lock files left out.
$tracked = @(GitPaths @('ls-files') | Where-Object { IsCounted $_ })
# A tracked text file's lines; 0 for a file that is gone or cannot be read (never a stop of the page).
function LinesOf([string] $f) {
    try { if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { return 0 }; return ([IO.File]::ReadAllLines((Join-Path $root $f))).Length } catch { return 0 }
}
function LinesUnder([string] $prefix) {
    $n = 0
    foreach ($f in $tracked) {
        if (-not ($f -eq $prefix -or $f.StartsWith($prefix + '/'))) { continue }
        if (-not (CountsLines $f)) { continue }
        $n += LinesOf $f
    }
    return $n
}
function CountMatches([string] $file, [string] $pattern) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return $null }
    return ([regex]::Matches((Get-Content -LiteralPath $file -Raw -Encoding UTF8), $pattern)).Count
}
function Mark([bool] $applies, [bool] $done) { if (-not $applies) { return '-' }; if ($done) { return 1 }; return 0 }
# A document's step from the owner's mark on its review line: 1 when ok (lit), "half" when read,
# or ok but changed since his date (the page held until it changed), "rework" when to rework (a wrench),
# 0 when never read or with no line (dark); "-" when the part has no such document to have.
function DocStep([bool] $applies, [string] $file) {
    if (-not $applies) { return '-' }
    if (-not $file -or -not $docState.ContainsKey($file)) { return 0 }
    $d = $docState[$file]
    if ($d.state -notin 'reviewed', 'changed', 'locked') { return 0 }
    $m = 'read'
    if ($d.Contains('mark')) { $m = $d['mark'] }
    if ($m -eq 'to rework') { return 'rework' }
    if ($m -eq 'ok' -and $d.state -ne 'changed') { return 1 }
    return 'half'
}
# The run log of a VALIDATION.md, read once by ReadValidation (the one reader): its last row, as
# {date, who, steps, verdict}, is the part's `run`; $null when the page has no run log or no dated row.
function LastRun($v) {
    if (-not $v -or -not $v.Contains('rows') -or -not @($v.rows).Count) { return $null }
    $cells = @($v.rows)[-1]
    $last = [ordered]@{ date = ($cells[0] -replace '^(\d{4}-\d{2}-\d{2}).*$', '$1'); who = ''; steps = ''; verdict = '' }
    if ($cells.Count -gt 1) { $last.who = $cells[1] }
    if ($cells.Count -gt 2) { $last.steps = $cells[2] }
    if ($cells.Count -gt 3) { $last.verdict = $cells[3] }
    return $last
}
# The step ids a cell of the run log names: `all` (every step of the page), a range `H-1 to H-3`, a list `H-2, H-4`.
function StepIdsIn([string] $text, [string[]] $all) {
    $ids = New-Object System.Collections.Generic.List[string]
    if ($text -match '(?i)^\s*all\b') { foreach ($a in $all) { $ids.Add($a) } }
    $rest = $text
    foreach ($m in [regex]::Matches($text, ('\b([HR])-(\d+)\s*(?:to|' + $script:enDash + '|' + $script:emDash + ')\s*(?:[HR]-)?(\d+)\b'))) {
        for ($i = [int] $m.Groups[2].Value; $i -le [int] $m.Groups[3].Value; $i++) { $ids.Add(('{0}-{1}' -f $m.Groups[1].Value, $i)) }
        $rest = $rest.Replace($m.Value, ' ')
    }
    foreach ($m in [regex]::Matches($rest, '\b([HR]-\d+)\b')) { $ids.Add($m.Groups[1].Value) }
    return @($ids | Select-Object -Unique)
}
# A verdict's word for its steps (the words the method's run logs use): the clause with its step ids and
# their joining words taken out starts with its verdict. "failed": red, failed, fail, ko, not ok, not green, not
# passed; "none": not run, not exercised, not walked, not tried, still to walk (no run, the step stays owed); "good":
# green, ok, pass, passed. Any other word is "unknown": shown as such, never guessed good or failed.
function Judge([string] $text) {
    $t = ($text -replace '\b[HR]-\d+\b', ' ' -replace ('(?i)^(\s*(,|and|to|all|' + $script:enDash + '|' + $script:emDash + '|:)\s*)+'), ' ').Trim().ToLowerInvariant()
    $t = ($t -replace ('^[\s,:;' + $script:enDash + $script:emDash + '-]+'), '').Trim()
    if ($t -match '^(red|failed|fail|ko|not (ok|green|passed|pass))\b') { return 'failed' }
    if ($text -match '(?i)\bnot (run|exercised|walked|tried)\b|\bstill to walk\b') { return 'none' }
    if ($t -match '^(green|ok|pass|passed)\b') { return 'good' }
    return 'unknown'
}
# A VALIDATION.md's steps and what its run log says of each: the steps are the
# `- [ ] **H-n** <title>` / `**R-n**` lines, a nested `- Waits on: <text>` line kept; the run log is the last table
# headed `| Date | Who | Steps | Verdict |`; a row's verdict split on "; " judges the steps a clause names, the clause
# without a step the rest of the row's. A step's state is its latest row's that judged it: good or failed.
# `state` is "none" (no page), "nosteps", "nolog", else "ok"; `word` the Parts tab's words for the run.
function ReadValidation([string] $file) {
    $v = [ordered]@{ state = 'none'; word = 'no validation page'; steps = @(); owed = 0; failed = 0; good = 0; unknown = 0; look = ''; rows = @() }
    if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { return $v }
    $lines = @(Get-Content -LiteralPath $file -Encoding UTF8)
    $steps = [ordered]@{}; $cur = $null
    $tables = @(); $tab = $null
    foreach ($l in $lines) {
        if ($l -match '^- \[[ xX]\] \*\*([HR]-\d+)\*\*\s*(.*)$') {
            $cur = [ordered]@{ id = $Matches[1]; title = (($Matches[2] -replace '\*\*|`', '').Trim()); waits = ''; run = ''; date = '' }
            $steps[$cur.id] = $cur; $tab = $null; continue
        }
        if ($cur -and $l -match '^\s+- [Ww]aits on:\s*(.*)$') { $cur.waits = (($Matches[1] -replace '\*\*|`|(?<!\w)_|_(?!\w)', '').Trim()); continue }
        if ($l -match '^\s+-\s') { continue }
        if ($l -match '^\s*$') { $cur = $null; continue }
        $cur = $null
        if ($l -match '^\|\s*Date\s*\|\s*Who\s*\|\s*Steps\s*\|\s*Verdict\s*\|') { $tab = New-Object System.Collections.ArrayList; $tables += , $tab; continue }
        if ($null -ne $tab -and $l -match '^\|') { if ($l -match '^\|\s*(\d{4}-\d{2}-\d{2})') { [void] $tab.Add($l) }; continue }
        if ($l -notmatch '^\|') { $tab = $null }
    }
    # the run log's rows as cells, kept for the part's `run` (LastRun)
    if ($tables.Count) { foreach ($row in $tables[-1]) { $v.rows += , @($row.Trim().Trim('|') -split '\|' | ForEach-Object { $_.Trim() }) } }
    if (-not $steps.Count) { $v.state = 'nosteps'; $v.word = 'no steps'; return $v }
    $all = @($steps.Keys)
    if (-not $tables.Count) { $v.state = 'nolog'; $v.word = 'no run log' }
    else {
        $v.state = 'ok'
        foreach ($cells in $v.rows) {
            if ($cells.Count -lt 4) { continue }
            $date = ($cells[0] -replace '^(\d{4}-\d{2}-\d{2}).*$', '$1')
            $named = @(StepIdsIn $cells[2] $all | Where-Object { $steps.Contains($_) })
            $left = New-Object System.Collections.Generic.List[string]; foreach ($s in $named) { $left.Add($s) }
            $plain = @()
            foreach ($clause in ($cells[3] -split ';')) {
                $ids = @(StepIdsIn $clause @())
                if (-not $ids.Count) { $plain += $clause; continue }
                $j = Judge $clause
                foreach ($s in $ids) {
                    if (-not $steps.Contains($s)) { continue }
                    [void] $left.Remove($s)
                    if ($j -ne 'none') { $steps[$s].run = $j; $steps[$s].date = $date }
                }
            }
            $jr = Judge $(if ($plain.Count) { $plain -join ';' } else { $cells[3] })
            if ($jr -ne 'none') { foreach ($s in $left) { $steps[$s].run = $jr; $steps[$s].date = $date } }
        }
    }
    $v.steps = @($steps.Values)
    $v.good = @($v.steps | Where-Object { $_.run -eq 'good' }).Count
    $v.failed = @($v.steps | Where-Object { $_.run -eq 'failed' }).Count
    $v.unknown = @($v.steps | Where-Object { $_.run -eq 'unknown' }).Count
    if ($v.state -eq 'ok') {
        $v.owed = $v.steps.Count - $v.good
        if ($v.failed) { $v.word = '{0} failed' -f $v.failed }
        elseif ($v.unknown) { $v.word = '{0} verdict unknown' -f $v.unknown }
        elseif ($v.good -eq $v.steps.Count) { $v.word = 'all run {0}' -f (@(@($v.steps | ForEach-Object { $_.date }) | Sort-Object)[-1]) }
        elseif ($v.good -eq 0) { $v.word = 'nothing run' }
        else { $v.word = '{0} of {1} run' -f $v.good, $v.steps.Count }
    }
    # a Waits on line under a step with a good run is a leftover: never shown
    foreach ($s in $v.steps) { if ($s.run -eq 'good') { $s.waits = '' } }
    $v['look'] = RunLook $v
    return $v
}
# The run in the side bar's words (a reader's LOOKS): run-failed, run-rerun (a step changed since its good run),
# run-none, run-green, run-some; '' for a page with no step or no run log, which keeps its review dot.
function RunLook($v) {
    if ($v.state -ne 'ok') { return '' }
    $total = @($v.steps).Count
    $rerun = @($v.steps | Where-Object { $_.Contains('rerun') -and $_.rerun }).Count
    if ($v.failed) { return 'run-failed' }
    if ($v.unknown) { return 'run-unknown' }
    if ($rerun) { return 'run-rerun' }
    if (-not $v.good) { return 'run-none' }
    if ($v.good -eq $total) { return 'run-green' }
    return 'run-some'
}
# A page's steps as blocks, by id: the step's line (its checkbox read as empty) and the indented lines under it, the
# spaces at line ends left out; a line inside a code fence is none (as a reader prints a step).
function StepBlocks([string[]] $lines) {
    $out = @{}; $fence = $false; $cur = $null; $id = ''
    foreach ($l in (@($lines) + '')) {
        if ($l -match '^\s*(```|~~~)') { $fence = -not $fence; if ($cur) { if (-not $out.ContainsKey($id)) { $out[$id] = $cur -join "`n" }; $cur = $null }; continue }
        if ($fence) { continue }
        if ($l -match '^\s{0,3}[-*]\s+\[[ xX]\]\s+\*\*([HR]-\d+)\*\*') {
            if ($cur -and -not $out.ContainsKey($id)) { $out[$id] = $cur -join "`n" }
            $id = $Matches[1]; $cur = @((($l -replace '\[[ xX]\]', '[ ]').TrimEnd())); continue
        }
        if ($cur -and $l -match '^\s+\S') { $cur += $l.TrimEnd(); continue }
        if ($cur) { if (-not $out.ContainsKey($id)) { $out[$id] = $cur -join "`n" }; $cur = $null }
    }
    return $out
}
# A step to run again (the side bar's run-rerun): run green on a day, its block different today from the block the
# page held at the end of that day. The pages as they stood are fetched with the marks' versions, one git call.
function RerunSpecs($p) {
    $v = $p.validation; $f = $p.files['validation']
    if (-not $f -or $v.state -ne 'ok') { return @() }
    return @(@($v.steps | Where-Object { $_.run -eq 'good' -and $_.date } | ForEach-Object { $_.date } | Select-Object -Unique) | ForEach-Object {
        $c = BaseCommit ('{0} 23:59:59' -f $_); if ($c) { '{0}:{1}' -f $c, $f } })
}
function MarkReruns($p) {
    $v = $p.validation; $f = $p.files['validation']
    if (-not $f -or $v.state -ne 'ok') { return }
    $today = $null
    foreach ($s in @($v.steps | Where-Object { $_.run -eq 'good' -and $_.date })) {
        $c = BaseCommit ('{0} 23:59:59' -f $s.date)
        if (-not $c) { continue }
        $then = StepBlocks (Shown ('{0}:{1}' -f $c, $f))
        if (-not $then.ContainsKey($s.id)) { continue }
        if ($null -eq $today) { $today = StepBlocks @(Get-Content -LiteralPath (Join-Path $root $f) -Encoding UTF8) }
        $s['rerun'] = ($today.ContainsKey($s.id) -and $today[$s.id] -cne $then[$s.id])
    }
    $n = @($v.steps | Where-Object { $_.Contains('rerun') -and $_.rerun }).Count
    if ($n -and -not $v.failed -and -not $v.unknown) { $v.word = '{0} to run again' -f $n }
    $v.look = RunLook $v
}

# A part cut in pages (the method's contract spec, its rule 15): each folder of the part's specifications/ holding a
# CONTRACT.md is a page with its own three pages. Each: its name (its folder's), its ten (10, 20...: its first
# numbered section or clause, null when it has none), its files and their looks, its clauses, its steps by hand and
# its run's word; in the order of their tens, then their names.
function PageTen([string] $file) {
    $text = Get-Content -LiteralPath $file -Raw -Encoding UTF8
    $m = [regex]::Match($text, '(?m)^##\s+(\d+)\.|\*\*C-(\d+)\.\d+\*\*')
    while ($m.Success) {
        $n = [int] $(if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value })
        if ($n -ge 10) { return ([int] [Math]::Floor($n / 10) * 10) }
        $m = $m.NextMatch()
    }
    return $null
}
function PagesOf([string] $path, [bool] $isFolder) {
    if (-not $isFolder) { return @() }
    $spec = Join-Path $path 'specifications'
    if (-not (Test-Path -LiteralPath $spec -PathType Container)) { return @() }
    $out = @()
    foreach ($d in @(Get-ChildItem -LiteralPath $spec -Directory | Sort-Object Name)) {
        $dir = ((Join-Path $spec $d.Name) -replace '\\', '/') -replace '^\./', ''
        $c = $dir + '/CONTRACT.md'
        if (-not (Test-Path -LiteralPath $c -PathType Leaf)) { continue }
        $pf = [ordered]@{}; $lk = [ordered]@{}
        foreach ($k in @('contract', 'readme', 'validation')) {
            $f = $dir + '/' + $(if ($k -eq 'readme') { 'README.md' } else { $k.ToUpperInvariant() + '.md' })
            if (Test-Path -LiteralPath $f -PathType Leaf) { $pf[$k] = $f; $lk[$k] = LookOf $f }
        }
        $v = ReadValidation $pf['validation']
        $ph = $null
        if ($pf.Contains('validation')) { $ph = CountMatches $pf.validation '(?m)^- \[[ x]\] \*\*H-\d+' }
        $out += [ordered]@{ name = $d.Name; ten = (PageTen $c); files = $pf; looks = $lk; clauses = (CountMatches $c '\*\*C-\d+\.\d+\*\*'); hand = $ph; run = $v.word; owed = $v.owed }
    }
    return @($out | Sort-Object -Property @{ Expression = { if ($null -eq $_.ten) { 9999 } else { $_.ten } } }, @{ Expression = { $_.name } })
}

$parts = @()
foreach ($r in $rows) {
    $isFolder = [bool] ($r.path -and $r.path -ne '-' -and (Test-Path -LiteralPath $r.path -PathType Container))
    $files = [ordered]@{}
    foreach ($k in @('contract', 'readme', 'validation')) {
        $f = ''
        if ($isFolder) { $f = (Join-Path $r.path ($k.ToUpperInvariant() + '.md')) -replace '\\', '/' }
        if ($k -eq 'readme' -and $isFolder) { $f = (Join-Path $r.path 'README.md') -replace '\\', '/' }
        if ($f -and (Test-Path -LiteralPath $f -PathType Leaf)) { $files[$k] = $f }
    }
    # The contract pair applies when the part's folder holds a CONTRACT or a VALIDATION (a part of commands only does not).
    $hasPair = $files.Contains('contract') -or $files.Contains('validation')
    # The owner's word on each document, for the grey line: never, no line, read, ok, to rework.
    $docMarks = [ordered]@{}
    foreach ($k in @('contract', 'readme', 'validation')) {
        if ($files.Contains($k) -and $docState.ContainsKey($files[$k])) {
            $d = $docState[$files[$k]]
            $mw = 'never'
            if ($d.state -in 'reviewed', 'changed', 'locked') { $mw = 'read'; if ($d.Contains('mark')) { $mw = $d['mark'] } }
            elseif ($d.state -eq 'none') { $mw = 'no line' }
            $docMarks[$k] = $mw
        } elseif ($files.Contains($k) -and $review.state -ne 'ok') { $docMarks[$k] = 'unknown' }
    }
    # the validation page read once: its steps, its run log, and its last row as the part's `run`
    $val = ReadValidation $files['validation']
    $run = LastRun $val
    $val.Remove('rows')
    $sc = DocStep $hasPair $files['contract']
    $sr = DocStep $isFolder $files['readme']
    $sv = DocStep $hasPair $files['validation']
    $steps = [ordered]@{
        contract   = $sc
        readme     = $sr
        validation = $sv
        desk       = (Mark $hasPair ($sc -eq 1 -and $sr -eq 1 -and $sv -eq 1 -and $null -ne $run))
        bench      = (Mark $hasPair ($r.stage -in 'validated', 'released'))
        locked     = (Mark $hasPair ($r.edits -eq 'locked' -or $r.stage -eq 'released'))
    }
    $pm = [ordered]@{}
    if ($planned.ContainsKey($r.name)) { foreach ($k in $planned[$r.name]) { $pm[$k] = 1 } }
    # Needs the owner: the first clause of `next` that names him.
    $needs = ''
    foreach ($c in ($r.next -split ';')) {
        if ($c -match '\b(the owner|owner''s|your|you)\b') { $needs = $c.Trim().TrimEnd('.'); break }
    }
    $counted = $null
    if ($countOf.ContainsKey($r.name) -and $gateCounts.ContainsKey($countOf[$r.name])) { $counted = $gateCounts[$countOf[$r.name]] }
    $clauses = $null; $hand = $null
    if ($files.Contains('contract')) { $clauses = CountMatches $files.contract '\*\*C-\d+\.\d+\*\*' }
    if ($files.Contains('validation')) { $hand = CountMatches $files.validation '(?m)^- \[[ x]\] \*\*H-\d+' }
    # A part cut in pages: each folder of its specifications/ holding a CONTRACT.md, with its own three pages; the
    # part's clauses and steps count the root's and every page's.
    $pages = @(PagesOf $r.path $isFolder)
    foreach ($pg in $pages) {
        if ($null -ne $pg.clauses) { $clauses = [int] $clauses + $pg.clauses }
        if ($null -ne $pg.hand) { $hand = [int] $hand + $pg.hand }
    }
    $mine = @()
    if ($docsOfRow.ContainsKey($r.name)) { $mine = @($docsOfRow[$r.name]) }
    $unread = @($mine | Where-Object { $_.state -eq 'never' }).Count
    # What of this part waits for the owner: a document never read, or changed since his mark (by its
    # text, Settle above); the three documents first, by their name, then the others by their path. Nothing else
    # makes a card say "needs you": the words of `next` and a row older than its code do not.
    $waits = @()
    $own = @{}
    foreach ($k in @('contract', 'readme', 'validation')) { if ($files.Contains($k)) { $own[$files[$k]] = $k.ToUpperInvariant() } }
    $ordered = @($mine | Sort-Object -Property @{ Expression = { if ($own.ContainsKey($_.name)) { 0 } else { 1 } } }, @{ Expression = { $_.name } })
    foreach ($d in $ordered) {
        $label = $d.name
        if ($own.ContainsKey($d.name)) { $label = $own[$d.name] }
        # `kind` and `first`: a page that answers him or changes a promise is read first: one
        # reworked since his "to rework", one holding an answer to a note of his not okayed, a CONTRACT whose clauses moved
        $answer = $d.Contains('answer')
        $w = $null
        if ($d.state -eq 'never') { $w = [ordered]@{ doc = $d.name; label = $label; why = 'never read'; kind = 'never' } }
        elseif ($d.state -eq 'changed') {
            $mk = 'read'; if ($d.Contains('mark')) { $mk = $d['mark'] }
            $at = $d.date; if ($d.Contains('hour')) { $at = '{0} {1}' -f $d.date, $d['hour'] }
            $w = [ordered]@{ doc = $d.name; label = $label; why = ('changed since your {0} of {1}' -f $mk, $at); kind = 'changed' }
            if ($mk -eq 'to rework') { $w.why = 'reworked since your "to rework" of {0}' -f $at; $w.kind = 'reworked' }
            elseif ($d.Contains('promise')) { $w.kind = 'promise' }
        }
        elseif ($answer) { $w = [ordered]@{ doc = $d.name; label = $label; why = 'answers your note'; kind = 'answer' } }
        if (-not $w) { continue }
        if ($answer -and $w.kind -ne 'answer') { $w.why = '{0}; answers your note' -f $w.why }
        $w['first'] = ($w.kind -in 'reworked', 'answer', 'promise') -or $answer
        $w['answer'] = [bool] $answer
        $waits += $w
    }
    # A parked part, and a row not the project's own, stay quiet (a parked part is just parked, unless there is a real issue): nothing of theirs waits for him, counts in a figure or sits in a list.
    $quiet = QuietOf $r
    if ($quiet) { $waits = @() }
    # each page's look in the side bar's words (a reader's LOOKS): ok, read, changed, never, rework, reworked, none
    $looks = [ordered]@{}
    foreach ($k in @('contract', 'readme', 'validation')) {
        if (-not $files.Contains($k)) { continue }
        $looks[$k] = LookOf $files[$k]
    }
    # the one next thing for him on Parts: YoursOf, once the steps to run again are known (below)
    $yours = [ordered]@{ kind = 'none'; doc = ''; why = ''; step = ''; title = ''; date = '' }
    $code =(GitOut @('log', '-1', '--format=%ad', '--date=short', '--', $r.path)) | Select-Object -First 1
    if (-not $code) { $code = '' }
    $stale = ($r.changed -match '^\d{4}-\d{2}-\d{2}$') -and $code -and ([string]::CompareOrdinal($r.changed, $code) -lt 0)
    $parts += [ordered]@{
        name = $r.name; what = $r.what; path = $r.path; folder = (($r.path -split '/')[0])
        lines = (LinesUnder $r.path); stage = $r.stage; edits = $r.edits; method = $r.method; needs = $needs; waits = $waits
        steps = $steps; files = $files; marks = $docMarks; run = $run; planned_marks = $pm
        clauses = $clauses; tests = $counted; hand = $hand; docs = $mine.Count; unread = $unread; pages = $pages
        changed = $r.changed; code = $code; stale = [bool] $stale; quiet = $quiet; validation = $val; looks = $looks; yours = $yours
        family_word = $r.family.Trim()
        last = @(Clauses $r.last); next = @(Clauses $r.next)
    }
}
# the steps to run again: every page as it stood on its runs' days, fetched in one git call, then compared
ShowMany @($parts | ForEach-Object { RerunSpecs $_ })
foreach ($p in $parts) { MarkReruns $p }
# The one next thing for him on Parts (he reads not everything, he is guided), in
# this order: a picked page of this part not done, the first in the pick's order; else an answer waiting in one of its
# pages; else a step to walk again: one that failed, with its day (`again`, why "failed"),
# else one whose words changed since its good run (why "rerun"), the first in the page's order; else its first step by
# hand never run; else none. A quiet part has none.
function YoursOf($p) {
    $y = $p.yours
    if ($p.quiet) { return }
    $val = $p.validation
    $pk = $null
    if ($pick) { $pk = @($pick.items | Where-Object { -not $_.top -and -not $_.done -and $_.part -eq $p.name }) | Select-Object -First 1 }
    $aw = @($p.waits | Where-Object { $_.answer }) | Select-Object -First 1
    $fa = $null; $rr = $null; $st = $null
    if ($val.state -eq 'ok') {
        $fa = @($val.steps | Where-Object { $_.run -eq 'failed' }) | Select-Object -First 1
        $rr = @($val.steps | Where-Object { $_.Contains('rerun') -and $_.rerun }) | Select-Object -First 1
        $st = @($val.steps | Where-Object { -not $_.run }) | Select-Object -First 1
    }
    if ($pk) { $y.kind = 'pick'; $y.doc = $pk.file; $y.why = $pk.why }
    elseif ($aw) { $y.kind = 'answer'; $y.doc = $aw.doc; $y.why = 'answers your note' }
    elseif ($fa) { $y.kind = 'again'; $y.step = $fa.id; $y.title = $fa.title; $y.why = 'failed'; $y.date = $fa.date }
    elseif ($rr) { $y.kind = 'again'; $y.step = $rr.id; $y.title = $rr.title; $y.why = 'rerun'; $y.date = $rr.date }
    elseif ($st) { $y.kind = 'step'; $y.step = $st.id; $y.title = $st.title }
}
foreach ($p in $parts) { YoursOf $p }

# -- the families (C-6.7) ---------------------------------------------------------------------------------------
# Parts that live together are one row. The guess, on the parts whose row says no `family:` (a quiet part is in none):
# three or more under one folder (a part's path's parent, never the root) are one family, named after the folder; then,
# of the parts left, inside a folder (the root too), three or more whose names start alike (the start up to the first
# `_` or `-`) are one family, named after that start. A row's `family: <word>` puts it in the family of that word, with
# the others saying it; `family: none` keeps it out of any. Each part's `family` {key, name, why} or $null; `families`
# the list in the table's order, each with its members.
$famOf = @{}; $famList = [ordered]@{}
function FamParent([string] $path) { $i = $path.LastIndexOf('/'); if ($i -gt 0) { return $path.Substring(0, $i) }; return '' }
function FamStart([string] $name) { if ($name -match '^([^_-]+)[_-].') { return $Matches[1] }; return '' }
function FamAdd([string] $key, [string] $nm, [string] $why, $p) {
    if (-not $famList.Contains($key)) { $famList[$key] = [ordered]@{ key = $key; name = $nm; why = $why; members = @() } }
    $famList[$key].members += $p.name
    $famOf[$p.name] = $key
}
$famFree = @($parts | Where-Object { -not $_.quiet -and -not $_.family_word })
foreach ($p in @($parts | Where-Object { -not $_.quiet -and $_.family_word -and $_.family_word -ne 'none' })) {
    FamAdd ('word:' + $p.family_word) $p.family_word ('its row says family: {0}' -f $p.family_word) $p
}
$byFolder = [ordered]@{}
foreach ($p in $famFree) { $f = FamParent ([string] $p.path); if (-not $byFolder.Contains($f)) { $byFolder[$f] = @() }; $byFolder[$f] += $p }
$NUM = @('no', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve')
function Num([int] $n) { if ($n -lt $NUM.Count) { return $NUM[$n] }; return [string] $n }
foreach ($f in @($byFolder.Keys)) {
    $ps = @($byFolder[$f])
    if ($f -and $ps.Count -ge 3) {
        $leaf = ($f -split '/')[-1] -replace '^\.', ''
        foreach ($p in $ps) { FamAdd ('folder:' + $f) ('the {0} {1}' -f (Num $ps.Count), $leaf) ('{0} parts under {1}/' -f (Num $ps.Count), $f) $p }
        continue
    }
    $byStart = [ordered]@{}
    foreach ($p in $ps) { $s = FamStart $p.name; if ($s) { if (-not $byStart.Contains($s)) { $byStart[$s] = @() }; $byStart[$s] += $p } }
    foreach ($s in @($byStart.Keys)) {
        $sp = @($byStart[$s])
        if ($sp.Count -lt 3) { continue }
        $where = $(if ($f) { 'under {0}/' -f $f } else { 'at the root' })
        foreach ($p in $sp) { FamAdd ('start:' + $f + '|' + $s) ('the {0} {1}' -f (Num $sp.Count), $s) ('{0} parts {1} whose names start {2}' -f (Num $sp.Count), $where, $s) $p }
    }
}
foreach ($p in $parts) {
    $p['family'] = $null
    if ($famOf.ContainsKey($p.name)) { $fm = $famList[$famOf[$p.name]]; $p['family'] = [ordered]@{ key = $fm.key; name = $fm.name; why = $fm.why } }
}
# in the table's order: a family where its first member's row is
$families = @()
foreach ($p in $parts) { if ($famOf.ContainsKey($p.name)) { $fm = $famList[$famOf[$p.name]]; if (@($families | Where-Object { $_.key -eq $fm.key }).Count -eq 0) { $families += $fm } } }

# -- the tree, its growth --------------------------------------------------------------------------------------
# What the road file hides (page_hide_kinds, page_hide_paths): left out of the bar and the weeks, named apart.
$hide = ReadHide $root
$hideKinds = @($hide.kinds | Where-Object { $areas -contains $_ } | Select-Object -Unique)
$shownAreas = @($areas | Where-Object { $hideKinds -notcontains $_ })
$hideNote = @($hide.warnings) + @($hide.kinds | Where-Object { $areas -notcontains $_ } | ForEach-Object { '{0}: page_hide_kinds names "{1}", no kind of this page' -f $hide.from, $_ })
# Where a counted file goes: "not ours" (under a row not the project's own), "hidden" (a path the road file hides,
# or a hidden kind), else its kind.
function Place([string] $f) {
    if (UnderOne $f $notOursPaths) { return 'not ours' }
    if (UnderOne $f $hide.paths) { return 'hidden' }
    $a = Area $f
    if ($hideKinds -contains $a) { return 'hidden' }
    return $a
}
$tree = AreaMap
$otherBy = @{}
$notOursBy = [ordered]@{}; foreach ($p in $notOursPaths) { $notOursBy[$p] = 0 }
$hiddenKindBy = [ordered]@{}; foreach ($k in $hideKinds) { $hiddenKindBy[$k] = 0 }
$hiddenPathBy = [ordered]@{}; foreach ($p in $hide.paths) { $hiddenPathBy[$p] = 0 }
foreach ($f in $tracked) {
    if (-not (CountsLines $f)) { continue }
    $n = LinesOf $f
    $pl = Place $f
    if ($pl -eq 'not ours') { $notOursBy[(UnderOne $f $notOursPaths)] += $n; continue }
    if ($pl -eq 'hidden') {
        $hp = UnderOne $f $hide.paths
        if ($hp) { $hiddenPathBy[$hp] += $n } else { $hiddenKindBy[(Area $f)] += $n }
        continue
    }
    $a = $pl
    $tree[$a] += $n
    if ($a -eq 'other' -and $n) { $k = FolderOf $f; if (-not $otherBy.ContainsKey($k)) { $otherBy[$k] = 0 }; $otherBy[$k] += $n }
}
foreach ($k in $hideKinds) { $tree.Remove($k) }
$tree['total'] = 0
foreach ($a in $shownAreas) { $tree['total'] += $tree[$a] }
$notOurs = [ordered]@{ lines = 0; paths = @() }
foreach ($p in $notOursBy.Keys) { $notOurs.lines += $notOursBy[$p]; $notOurs.paths += , @($p, $notOursBy[$p]) }
$hidden = [ordered]@{ from = $hide.from; kinds = @(); paths = @() }
foreach ($k in $hiddenKindBy.Keys) { $hidden.kinds += , @($k, $hiddenKindBy[$k]) }
foreach ($p in $hiddenPathBy.Keys) { $hidden.paths += , @($p, $hiddenPathBy[$p]) }
# other's five biggest folders by lines, so the page can say what "other" is.
$otherTop = @()
foreach ($e in @($otherBy.GetEnumerator() | Sort-Object -Property @{ Expression = 'Value'; Descending = $true }, @{ Expression = 'Key'; Descending = $false } | Select-Object -First 5)) { $otherTop += , @($e.Key, $e.Value) }
$tree['other_top'] = $otherTop

function Monday([datetime] $d) { $off = ([int]$d.DayOfWeek + 6) % 7; return $d.Date.AddDays(-$off) }
$weeks = [ordered]@{}
$current = $null
# `--no-renames`: a move is a removal of every line at the old path and an addition
# at the new one, each placed where it lands; read as a rename, its line carried only the diff, at the new path, so a
# file moved into a hidden, a "not ours" or an uncounted path kept its lines at the old place for ever, in weeks the tree no longer has.
foreach ($l in (GitOut @('log', '--first-parent', '--reverse', '--no-renames', '--date=short', '--format=@%ad', '--numstat'))) {
    if ($l -match '^@(\d{4}-\d{2}-\d{2})$') {
        $d = [datetime]::ParseExact($Matches[1], 'yyyy-MM-dd', $inv)
        $wk = (Monday $d).ToString('yyyy-MM-dd', $inv)
        if (-not $weeks.Contains($wk)) { $w = AreaMap; $w['commits'] = 0; $weeks[$wk] = $w }
        $weeks[$wk]['commits'] += 1
        $current = $wk
        continue
    }
    if ($current -and $l -match '^(\d+|-)\t(\d+|-)\t(.+)$') {
        $added = 0; $removed = 0
        if ($Matches[1] -ne '-') { $added = [int]$Matches[1] }
        if ($Matches[2] -ne '-') { $removed = [int]$Matches[2] }
        $np = GitPath $Matches[3]
        # a file left out of the tree is left out of its weeks too: the same lists (IsCounted, CountsLines)
        if (-not (IsCounted $np) -or -not (CountsLines $np)) { continue }
        # a file not ours, or hidden, is out of the weeks' kinds
        $pl = Place $np
        if ($shownAreas -contains $pl) { $weeks[$current][$pl] += ($added - $removed) }
    }
}
$growth = @()
if ($weeks.Count) {
    $cum = AreaMap
    $first = [datetime]::ParseExact(@($weeks.Keys)[0], 'yyyy-MM-dd', $inv)
    $lastMonday = Monday (Get-Date)
    for ($d = $first; $d -le $lastMonday; $d = $d.AddDays(7)) {
        $wk = $d.ToString('yyyy-MM-dd', $inv)
        $delta = 0; $commits = 0
        if ($weeks.Contains($wk)) {
            foreach ($a in $shownAreas) { $cum[$a] += $weeks[$wk][$a]; $delta += $weeks[$wk][$a] }
            $commits = $weeks[$wk]['commits']
        }
        $row = [ordered]@{ week = $wk }
        $total = 0
        foreach ($a in $shownAreas) { $row[$a] = [Math]::Max(0, $cum[$a]); $total += $row[$a] }
        $row['total'] = $total; $row['delta'] = $delta; $row['commits'] = $commits
        $growth += $row
    }
}
# The chart begins at the first week that holds real lines (C-7.4): the weeks before, whatever the date of
# the first commit (a README alone, a picture, a data file), are left out. `code_pace` the means since that week: the
# lines of this week's total spread over the days from that Monday to today (per week, per month of 30.44 days).
$firstReal = -1
for ($i = 0; $i -lt $growth.Count; $i++) { if ($growth[$i].total -gt 0) { $firstReal = $i; break } }
if ($firstReal -gt 0) { $growth = @($growth[$firstReal..($growth.Count - 1)]) }
$codePace = $null
if ($firstReal -ge 0 -and $growth.Count) {
    $since = [datetime]::ParseExact($growth[0].week, 'yyyy-MM-dd', $inv)
    $days = ((Get-Date).Date - $since).Days + 1
    $lines = [double] $growth[-1].total
    $codePace = [ordered]@{ since = $growth[0].week; days = $days; weeks = $growth.Count; per_week = [math]::Round($lines * 7 / $days); per_month = [math]::Round($lines * 30.4375 / $days) }
} elseif ($firstReal -lt 0) { $growth = @() }
# The target (C-7.5), as written: its weeks from this week's Monday, the chart's last point (the page cuts its axis at a
# fifth of its width).
if ($target) {
    $td = [datetime]::ParseExact($target.date, 'yyyy-MM-dd', $inv)
    $target['weeks'] = [math]::Round(($td - (Monday (Get-Date))).TotalDays / 7, 2)
}

# -- the tokens and the passes ---------------------------------------------------------------------------------
# The folder written: the repository's target/, or the one -Out names, read from the caller's folder at the start
# (the page of another repository read without writing into it).
if ($Out) {
    if (-not (Test-Path -LiteralPath $Out)) { New-Item -ItemType Directory -Path $Out -Force | Out-Null }
    $dir = $Out
} else { $dir = Join-Path $root 'target' }
# The page counts no token: it shows what usage.json and passes.json hold. When a counter stands beside it
# (claude-code/tokens/ from the root of the repository this script sits in), it runs the counter's two scripts
# first; without one, or with -NoTokens, it reads the two files as they are. A counter that fails is said: its exit
# code read, its last line kept; the page then says the logs could not be read and of which day the figures it still
# shows are. Its warning lines (a model without a rate, a transcript skipped) are passed on to this output.
$counter = Join-Path (Split-Path -Parent $PSScriptRoot) 'claude-code\tokens'
$tokFail = @()
if (-not $NoTokens -and (Test-Path -LiteralPath (Join-Path $counter 'usage.ps1') -PathType Leaf)) {
    foreach ($s in @('usage.ps1', 'passes.ps1')) {
        $said = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $counter $s) -Quiet -Root $root -Out $dir | ForEach-Object { "$_" })
        $code = $LASTEXITCODE
        foreach ($x in $said) { if ($x -match '^rates: no rate for |skipped, held by another process|found in two transcripts') { Write-Host $x } }
        if ($code -ne 0) { $tokFail += ('{0} (exit {1}{2})' -f $s, $code, $(if ($said.Count) { ': ' + $said[-1] } else { '' })) }
    }
}
$usage = ReadJson (Join-Path $dir 'usage.json')
$passLog = ReadJson (Join-Path $dir 'passes.json')
$tokens = [ordered]@{ transcripts = $false }
$tokWhy = ''
if ($tokFail.Count) {
    $tokWhy = 'the token logs could not be read; {0}' -f $(if ($usage -and $usage.generated) { 'these figures are of {0}' -f $usage.generated } else { 'no figure of an earlier run' })
    Say ('tokens: {0} failed: {1}' -f ($tokFail -join ', '), $tokWhy)
}
if ($tokWhy -and -not ($usage -and $usage.transcripts -and @($usage.rows).Count)) { $tokens = [ordered]@{ transcripts = $false; failed = $tokWhy } }
if ($usage -and $usage.transcripts -and @($usage.rows).Count) {
    $urows = @()
    # figures are per project, not the whole account: a row says whether its
    # rows are this repository's (`here`, as usage.json says): the page's default view sums those, the other the machine.
    foreach ($x in @($usage.rows)) {
        $all = [int64]$x.input + [int64]$x.cache_write + [int64]$x.cache_read + [int64]$x.output
        # [7] true for a pass's messages (a sub-agent's own transcript), false for the thread's,
        # null when usage.json is older and does not say
        $isPass = $null; if ($x.PSObject.Properties['pass']) { $isPass = [bool] $x.pass }
        $urows += , @($x.day, $x.project, $x.model, $all, [int64]$x.output, [double]$x.cost_usd, [bool]$x.here, $isPass)
    }
    $prow = @()
    $ptot = $null
    if ($passLog -and $passLog.transcripts) {
        # a priced pass adds its input (the three input kinds), its output and its dollars, read off
        # its own record in passes.json; an unpriced one adds three nulls and the page says "no record".
        foreach ($x in @($passLog.rows)) {
            if ($null -ne $x.usd) { $pin = [int64]$x.in + [int64]$x.cache_write + [int64]$x.cache_read; $pout = [int64]$x.out; $pusd = [double]$x.usd } else { $pin = $null; $pout = $null; $pusd = $null }
            $prow += , @($x.ended, $x.pass, $x.model, [double]$x.minutes, [int64]$x.tokens, $pin, $pout, $pusd, [bool]$x.here)
        }
        $ptot = [ordered]@{ passes = $passLog.totals.passes; minutes = $passLog.totals.minutes; tokens = $passLog.totals.tokens }
    }
    $tokens = [ordered]@{
        transcripts = $true; read = $usage.generated; since = $usage.since; days = $usage.days; sessions = $usage.sessions
        rates_read = $usage.rates_read; rates = $usage.rates
        # the models neither file could price, the day's and the passes' alike, as the two files name them
        unpriced = @(@($usage.unpriced) + @($(if ($passLog) { $passLog.unpriced } else { @() })) | Where-Object { $_ } | Sort-Object -Unique)
        failed = $tokWhy
        totals = [ordered]@{ all = $usage.totals.all; output = $usage.totals.output; cache_read = $usage.totals.cache_read; usd = $usage.totals.cost_usd; messages = $usage.totals.messages }
        rows = $urows; passes = $prow; passes_total = $ptot
        scoped = ($null -ne $usage.totals_here); here_messages = $(if ($usage.totals_here) { [int] $usage.totals_here.messages } else { 0 })
    }
    # The rows the page shows: this project's when the log says which are (`scoped`), else every row.
    $mineRows = @($usage.rows | Where-Object { -not $tokens.scoped -or $_.here })
    # `figures` (C-8.1): today, the last seven days (today and the six before) and since the first day, each
    # in dollars with its tokens apart: `in` the input and the cache written, `out` the output, `cache_read` the cache read.
    $todayS = (Get-Date).ToString('yyyy-MM-dd', $inv); $weekS = (Get-Date).Date.AddDays(-6).ToString('yyyy-MM-dd', $inv)
    function Figure($rs) {
        $f = [ordered]@{ usd = 0.0; in = [int64]0; out = [int64]0; cache_read = [int64]0 }
        foreach ($x in $rs) { $f.usd += [double] $x.cost_usd; $f.in += [int64] $x.input + [int64] $x.cache_write; $f.out += [int64] $x.output; $f.cache_read += [int64] $x.cache_read }
        $f.usd = [math]::Round($f.usd, 2)
        return $f
    }
    $firstDay = @($mineRows | ForEach-Object { [string] $_.day } | Sort-Object) | Select-Object -First 1
    $tokens['figures'] = [ordered]@{
        today = (Figure @($mineRows | Where-Object { [string] $_.day -eq $todayS }))
        week  = (Figure @($mineRows | Where-Object { [string]::CompareOrdinal([string] $_.day, $weekS) -ge 0 }))
        all   = (Figure $mineRows); since = $firstDay
    }
    # `models` (C-8.2): the layers by model in their fixed order, the family first (fable, mythos, opus, sonnet, haiku,
    # then any other by name, "?" last), within a family the newer name first.
    $famRank = @{ fable = 0; mythos = 1; opus = 2; sonnet = 3; haiku = 4 }
    $tokens['models'] = @(@($mineRows | ForEach-Object { [string] $_.model } | Select-Object -Unique) | Sort-Object -Property `
        @{ Expression = { if ($_ -eq '?') { 9 } else { $fm = ($_ -split '-')[0]; if ($famRank.ContainsKey($fm)) { $famRank[$fm] } else { 5 } } } },
        @{ Expression = { if ($famRank.ContainsKey(($_ -split '-')[0])) { '' } else { $_ } } },
        @{ Expression = { $_ }; Descending = $true })
    # `sessions` (C-8.3): a stretch of work with no pause over an hour in this project's messages, the
    # thread's and its passes' alike (usage.json's `minutes`, a message's minute; $null when the log is older and has
    # none). Newest first, each {start, end, day, part, subject, from, passes, pass_usd, thread_usd, usd, messages,
    # items}: `part` the time of day it began (night before 6, morning before 12, afternoon before 18, evening), or its
    # hour when another session of that day began in the same part; `subject` the road file's `sessions:` entries whose
    # `at` hour meets the session, or that no session meets and that lie within an hour of this one, joined in their
    # order (`from` "road"), else its passes' names joined and cut near eighty characters (`from`
    # "passes"), else ''; `items` its passes as tokens.passes draws them, each in the session its end falls in (or ends
    # at most ten minutes after). The three dollars are the sums of its messages'.
    $tokens['sessions'] = $null
    if ($usage.PSObject.Properties['minutes']) {
        $mins = @($usage.minutes | Where-Object { $_ -and @($_).Count -ge 8 } | Sort-Object -Property @{ Expression = { [string] $_[0] } })
        $ss = New-Object System.Collections.Generic.List[object]
        $cur = $null; $lastT = $null
        foreach ($m in $mins) {
            $t = [datetime]::ParseExact([string] $m[0], 'yyyy-MM-dd HH:mm', $inv)
            if ($null -eq $cur -or ($t - $lastT).TotalMinutes -gt 60) {
                $cur = [ordered]@{ start = [string] $m[0]; end = [string] $m[0]; day = ''; part = ''; subject = ''; from = ''; passes = 0; pass_usd = 0.0; thread_usd = 0.0; usd = 0.0; messages = 0; items = @() }
                $ss.Add($cur)
            }
            $cur.end = [string] $m[0]; $lastT = $t
            $cur.messages += [int] $m[2]
            if ([bool] $m[1]) { $cur.pass_usd += [double] $m[7] } else { $cur.thread_usd += [double] $m[7] }
        }
        $ps = @($prow | Where-Object { -not $tokens.scoped -or $_[8] })
        foreach ($pr in $ps) {
            $pe = [datetime]::ParseExact([string] $pr[0], 'yyyy-MM-dd HH:mm', $inv)
            $hit = $null
            foreach ($s in $ss) {
                $a = [datetime]::ParseExact($s.start, 'yyyy-MM-dd HH:mm', $inv); $b = [datetime]::ParseExact($s.end, 'yyyy-MM-dd HH:mm', $inv)
                if ($pe -ge $a -and $pe -le $b.AddMinutes(10)) { $hit = $s }
            }
            if ($hit) { $hit.items += , $pr }
        }
        $partOf = { param([int] $h) if ($h -lt 6) { 'night' } elseif ($h -lt 12) { 'morning' } elseif ($h -lt 18) { 'afternoon' } else { 'evening' } }
        # each `sessions:` entry to one session: the one its hour meets, else the nearest within an hour of it (the
        # pause that cuts a session); a session meeting several takes their names in their order, joined
        foreach ($s in $ss) { $s['named'] = @() }
        foreach ($e in @($sessionNames | Sort-Object -Property @{ Expression = { '{0} {1:00}' -f $_.day, $_.hour } })) {
            $h0 = [datetime]::ParseExact($e.day, 'yyyy-MM-dd', $inv).AddHours($e.hour); $h1 = $h0.AddMinutes(59)
            $best = $null; $gap = 61.0
            foreach ($s in $ss) {
                $a = [datetime]::ParseExact($s.start, 'yyyy-MM-dd HH:mm', $inv); $b = [datetime]::ParseExact($s.end, 'yyyy-MM-dd HH:mm', $inv)
                $d = 0.0
                if ($h0 -gt $b) { $d = ($h0 - $b).TotalMinutes } elseif ($h1 -lt $a) { $d = ($a - $h1).TotalMinutes }
                if ($d -lt $gap) { $best = $s; $gap = $d }
            }
            if ($best -and $gap -le 60) { $best.named += $e.name }
        }
        foreach ($s in $ss) {
            $a = [datetime]::ParseExact($s.start, 'yyyy-MM-dd HH:mm', $inv); $b = [datetime]::ParseExact($s.end, 'yyyy-MM-dd HH:mm', $inv)
            $s.day = $a.ToString('yyyy-MM-dd', $inv); $s.part = & $partOf $a.Hour
            $s.passes = @($s.items).Count
            $s.usd = [math]::Round($s.pass_usd + $s.thread_usd, 2); $s.pass_usd = [math]::Round($s.pass_usd, 2); $s.thread_usd = [math]::Round($s.thread_usd, 2)
            if (@($s.named).Count) { $s.subject = (@($s.named) -join '; '); $s.from = 'road' }
            elseif ($s.passes) {
                $j = (@($s.items | ForEach-Object { [string] $_[1] } | Select-Object -Unique) -join ', ')
                if ($j.Length -gt 80) { $cut = $j.Substring(0, 80); $sp = $cut.LastIndexOf(' '); if ($sp -gt 50) { $cut = $cut.Substring(0, $sp) }; $j = $cut.TrimEnd(',', ' ') + [string] [char] 0x2026 }
                $s.subject = $j; $s.from = 'passes'
            }
        }
        foreach ($s in $ss) { if (@($ss | Where-Object { $_ -ne $s -and $_.day -eq $s.day -and $_.part -eq $s.part }).Count) { $s['hour'] = $true } }
        foreach ($s in $ss) { if ($s.Contains('hour')) { $s.part = $s.start.Substring(11, 5); $s.Remove('hour') }; $s.Remove('named') }
        $newest = New-Object System.Collections.ArrayList
        for ($i = $ss.Count - 1; $i -ge 0; $i--) { [void] $newest.Add($ss[$i]) }
        $tokens['sessions'] = $newest.ToArray()
    }
}

# The counts at the top: the parts something waits for the owner in, and the rows older than their code (the
# agent's to bring up to date, never his).
$summary = [ordered]@{ needs_you = @($parts | Where-Object { @($_.waits).Count -gt 0 }).Count; rows_to_refresh = @($parts | Where-Object { $_.stale }).Count }
# The head's three figures: the pages that wait for his read and their parts (the "needs you" rule); the
# steps still owed and their parts (a step of a run log's page with no good run); the passes running and the
# branches green and waiting for a merge. A parked part and a row not ours count in none.
$loud = @($parts | Where-Object { -not $_.quiet })
$summary['pages_waiting'] = [int] (($loud | ForEach-Object { @($_.waits).Count } | Measure-Object -Sum).Sum)
$summary['parts_waiting'] = @($loud | Where-Object { @($_.waits).Count -gt 0 }).Count
$owing = @($loud | Where-Object { $_.validation.state -eq 'ok' -and $_.validation.owed -gt 0 })
$summary['steps_owed'] = [int] (($owing | ForEach-Object { $_.validation.owed } | Measure-Object -Sum).Sum)
$summary['parts_owed'] = $owing.Count
$summary['running'] = @($branches | Where-Object { $_.state -eq 'running' }).Count
$summary['to_merge'] = @($branches | Where-Object { $_.state -in 'green', 'waiting' }).Count
# the one line of pages to read, split in two: those that answer him or change a promise, and the rest
$summary['pages_first'] = [int] (($loud | ForEach-Object { @($_.waits | Where-Object { $_.first }).Count } | Measure-Object -Sum).Sum)
$summary['pages_rest'] = $summary['pages_waiting'] - $summary['pages_first']

# -- the object ------------------------------------------------------------------------------------------------
$data = [ordered]@{
    project    = [ordered]@{ name = $name; line = $line }
    generated  = (Get-Date).ToString('yyyy-MM-dd HH:mm', $inv)
    by         = $agent
    agent      = $agent
    public     = [bool] $Public
    branch     = $branch
    pushed     = $pushed
    gate       = $gate
    branches   = $branches
    merges     = $merges
    road_note  = $roadNote
    road       = $road
    now        = $now
    pick       = $pick
    parts      = $parts
    families   = $families
    documents  = $documents
    summary    = $summary
    warnings   = @($script:warnings)
    areas      = $shownAreas
    areas_from = $areaSet.from
    areas_note = @(@($areaSet.warnings) + $hideNote)
    tree       = $tree
    not_ours   = $notOurs
    hidden     = $hidden
    growth     = $growth
    code_pace  = $codePace
    target     = $target
    tokens     = $tokens
    sources    = "the table, the gate's record, the review check, the road, git"
}

# -- the placeholders: every string replaced, then nothing watched may be left ---------------------------------
function Scrub([string] $s) {
    foreach ($pair in $placeholders.replace) { $s = [regex]::Replace($s, [regex]::Escape($pair[0]), $pair[1], 'IgnoreCase') }
    return $s
}
function ScrubValue($v) {
    if ($null -eq $v) { return $null }
    if ($v -is [string]) { return (Scrub $v) }
    if ($v -is [System.Collections.IDictionary]) {
        $o = [ordered]@{}
        foreach ($k in @($v.Keys)) { $o[(Scrub ([string] $k))] = ScrubValue $v[$k] }
        return $o
    }
    if ($v -is [System.Management.Automation.PSCustomObject]) {
        $o = [ordered]@{}
        foreach ($pr in $v.PSObject.Properties) { $o[(Scrub ([string] $pr.Name))] = ScrubValue $pr.Value }
        return $o
    }
    if ($v -is [System.Collections.IList]) {
        $a = New-Object System.Collections.ArrayList
        foreach ($x in $v) { [void] $a.Add((ScrubValue $x)) }
        return , ($a.ToArray())
    }
    return $v
}
# The names are replaced on the public copy only: without -Public the page and its data carry
# the repository's words as they are, no replacement and no stop; with it, every string replaced, then any watched
# word left stops the generation.
if (-not $Public) { $placeholders = @{ replace = @(); watch = @() } }
$data = ScrubValue $data
$script:left = @()
function FindWatched($v, [string] $where) {
    if ($null -eq $v) { return }
    if ($v -is [string]) {
        foreach ($w in $placeholders.watch) { if ($v.IndexOf($w, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $script:left += ("'{0}' in {1}" -f $w, $where) } }
        return
    }
    if ($v -is [System.Collections.IDictionary]) { foreach ($k in @($v.Keys)) { FindWatched ([string] $k) ($where + ' (a key)'); FindWatched $v[$k] ($where + '.' + $k) }; return }
    if ($v -is [System.Collections.IList]) { $i = 0; foreach ($x in $v) { FindWatched $x ('{0}[{1}]' -f $where, $i); $i++ }; return }
}
foreach ($k in @($data.Keys)) { FindWatched $data[$k] $k }
if ($script:left.Count) {
    Write-Host 'STILL NAMED after the placeholders, nothing written:'
    $script:left | Select-Object -Unique | ForEach-Object { Write-Host ('  ' + $_) }
    exit 1
}

try { $jsonText = ConvertTo-Json -InputObject $data -Depth 12 -Compress }
catch {
    # Name the key that cannot be written, so a bad shape is found in one run.
    foreach ($k in @($data.Keys)) {
        try { $null = ConvertTo-Json -InputObject $data[$k] -Depth 12 -Compress } catch { Write-Host ("cannot write {0}: {1}" -f $k, $_.Exception.Message) }
    }
    throw
}
# Every < and > of the data written as < and >, whatever the PowerShell (5.1's ConvertTo-Json does it, 7's
# does not): a "</script>" inside a string can never close the data block. Outside a string JSON holds neither sign.
$jsonText = $jsonText.Replace('<', '<').Replace('>', '>')
if ($jsonText -match '</script') { Write-Host 'a raw </script> is in the JSON: nothing written'; exit 1 }

# -- the files -------------------------------------------------------------------------------------------------
if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
$page = $null
if ($Html -or -not $Json) {
    $template = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'project_page.html') -Raw -Encoding UTF8
    $page = [regex]::Replace($template, '(?s)<script id="data" type="application/json">.*?</script>', { param($m) '<script id="data" type="application/json">' + $jsonText + '</script>' })
    # The page as a whole: the template's own words too.
    $hits = @($placeholders.watch | Where-Object { $page.IndexOf($_, [StringComparison]::OrdinalIgnoreCase) -ge 0 })
    if ($hits.Count) { Write-Host ('STILL NAMED in the page, nothing written: ' + ($hits -join ', ')); exit 1 }
}
if ($Json) {
    $out = Join-Path $dir 'project_view.json'
    WriteWhole $out $jsonText
    Write-Host $out
}
if ($page) {
    $out = Join-Path $dir 'project_page.html'
    WriteWhole $out $page
    Write-Host ('{0} ({1} KB)' -f $out, [math]::Round($page.Length / 1KB))
    if ($Open) { Start-Process $out }
}
exit 0
