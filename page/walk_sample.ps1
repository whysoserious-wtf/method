<#
.SYNOPSIS
    The walk's own repository (C-4.8): a small made-up repository under target/walk-sample/, the same at each run, and
    its project page.

.DESCRIPTION
    The page's walk by hand (VALIDATION.md) reads and changes this sample only, never the real repository, so a step
    reads the same whatever the day and whatever the real repository holds. Each run removes the folder and makes it
    again: a git repository of its own, its commits at dates counted back from the day of the run (the code's weeks
    from the Monday of this week, the tokens' days from today), fixed names, fixed texts, fixed line counts. Then the
    page is made by the generator beside this script (-Root the sample, -NoTokens: the canned token logs of the
    sample's target/ are read), and its path printed.

    What the sample holds, the states a step of the walk shows:
      parts     alpha (test: three pages ok, unchanged, two steps run green); beta (design: CONTRACT.md ok then C-4.2
                reworded the same afternoon, after the hour of the mark the reader's record gives; README.md ok,
                unchanged, a note of the owner answered and not okayed; VALIDATION.md never read: H-1 run green then
                its words changed, H-2 never run, H-3 failed); gamma (design: three pages never read, one step, no run);
                a family under tools/ (tool_one, tool_two whose CONTRACT.md changed since its ok, tool_three); delta
                (design: a part cut in pages, its three pages ok at its root and its H-001 run green; the page reading,
                sections 10 to 19, two clauses, its three pages ok, H-101 run green; the page writing, sections 20 to
                29, three clauses, its contract never read, H-201 never run); old
                (parked); vendor (not ours: no stage, edits ask, its code lines apart)
      road      two moves (Walk, Decide), a pick of three pages, two steps done, one now, two next, two later, a target
                twenty-one days ahead at the tree's lines plus 500, one session's subject, notes/ hidden
      code      six weeks: real lines the first, the front the second, the parts' pages the fourth, a file moved into
                notes/ the fifth, a few lines this week; vendor/ not ours
      tokens    six days ending today, two models, the thread and three passes: $3.00 today, $12.00 the last seven
                days, $20.00 since the first day; six sessions, the oldest named by the road file, the newest by its
                passes, the others the thread alone
      gate      a green run of the day before

    Nothing is downloaded, nothing is written outside the sample's folder. The folder is target/walk-sample/ of this
    script's own repository, or the one -Into names, which must lie under that same target/; any other place is
    refused, and so is a folder that holds something else than an earlier sample.

.PARAMETER Open
    Open the page in the default browser once made.
.PARAMETER Into
    The sample's folder, under this repository's target/ only (the checks make theirs there). Default:
    target/walk-sample.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File page/walk_sample.ps1 -Open

.NOTES
    Windows PowerShell 5.1 compatible. Exit 0 with the page's path printed last, 1 on a refusal or a failure.
#>
[CmdletBinding()]
param(
    [switch] $Open,
    [string] $Into = ''
)

$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
$utf8 = New-Object System.Text.UTF8Encoding($false)
$repo = Split-Path -Parent $PSScriptRoot
$targetDir = [IO.Path]::GetFullPath((Join-Path $repo 'target')).TrimEnd('\', '/')

# -- where: under this repository's target/, nowhere else ------------------------------------------------------
if ($Into) { $dest = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Into) } else { $dest = Join-Path $targetDir 'walk-sample' }
$dest = [IO.Path]::GetFullPath($dest).TrimEnd('\', '/')
if (-not $dest.StartsWith($targetDir + '\', [StringComparison]::OrdinalIgnoreCase)) {
    Write-Host ('walk_sample: refused, {0} is not under {1}: the sample is made under this repository''s target/ only' -f $dest, $targetDir)
    exit 1
}
$marker = Join-Path $dest '.walk-sample'
if (Test-Path -LiteralPath $dest) {
    if (-not (Test-Path -LiteralPath $dest -PathType Container)) { Write-Host ('walk_sample: refused, {0} is a file' -f $dest); exit 1 }
    $held = @(Get-ChildItem -LiteralPath $dest -Force)
    if ($held.Count -and -not (Test-Path -LiteralPath $marker -PathType Leaf)) {
        Write-Host ('walk_sample: refused, {0} holds files that are no earlier sample (no .walk-sample in it): nothing removed' -f $dest)
        exit 1
    }
    Remove-Item -LiteralPath $dest -Recurse -Force
}
New-Item -ItemType Directory -Path $dest | Out-Null

# -- the days: the code's from this week's Monday, the tokens' from today ---------------------------------------
$D = (Get-Date).Date
$M = $D.AddDays(-(([int] $D.DayOfWeek + 6) % 7))
function Day([datetime] $base, [int] $n) { return $base.AddDays($n).ToString('yyyy-MM-dd', $inv) }
function At([datetime] $base, [int] $n, [int] $h, [int] $m = 0) { return $base.AddDays($n).AddHours($h).AddMinutes($m) }
$markDay = Day $M -14           # the owner's marks
$offset = (Get-Date).ToString('zzz', $inv)

# -- the files ---------------------------------------------------------------------------------------------------
function Put([string] $rel, [string[]] $lines) {
    $p = Join-Path $dest $rel
    $dir = Split-Path -Parent $p
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [IO.File]::WriteAllText($p, (($lines -join "`n") + "`n"), $utf8)
}
# n lines of a file whose lines say nothing but their place
function Filler([string] $fmt, [int] $n) { return @(1..$n | ForEach-Object { $fmt -f $_ }) }
# a page with its review line; this file stays ASCII (Windows PowerShell reads a script without a byte order mark in
# the system's code page): its title's " -- " is written as an em dash, the review line's dot by its code
function Doc([string] $rel, [string] $title, [string] $review, [string[]] $body) {
    $title = $title.Replace(' -- ', (' {0} ' -f [char] 0x2014))
    Put $rel (@("# $title", '', ('> written by the agent {0} {1} reviewed by the owner: {2}' -f (Day $M -21), [char] 0x00B7, $review), '') + $body)
}
function G([string[]] $a) {
    $ErrorActionPreference = 'Continue'
    $out = @(& git.exe -C $dest -c user.name=Sample -c user.email=sample@example.invalid -c commit.gpgsign=false -c core.autocrlf=false @a 2>&1 | ForEach-Object { "$_" })
    if ($LASTEXITCODE -ne 0) { throw ('git {0}: {1}' -f ($a -join ' '), ($out -join ' | ')) }
}
function CommitAt([datetime] $when, [string] $msg) {
    $s = $when.ToString('yyyy-MM-ddTHH:mm:ss', $inv)
    $env:GIT_AUTHOR_DATE = $s; $env:GIT_COMMITTER_DATE = $s
    try { G @('add', '-A'); G @('commit', '-q', '-m', $msg) } finally { Remove-Item Env:GIT_AUTHOR_DATE, Env:GIT_COMMITTER_DATE -ErrorAction SilentlyContinue }
}

$runLog = @('## Run log', '', '| Date | Who | Steps | Verdict | Notes |', '|---|---|---|---|---|')
$status = @(
    '# The sample''s table, made by page/walk_sample.ps1: the same at each run.',
    'parts:',
    ('  alpha:      {{ stage: test, edits: open, path: alpha, changed: {0}, what: "The sample''s finished part: its three pages okayed, its two steps walked green", last: "both steps walked green", next: "nothing waits" }}' -f (Day $M 0)),
    ('  beta:       {{ stage: design, edits: open, path: beta, changed: {0}, what: "A part under way: a promise changed since your ok, your note answered, a step failed", last: "C-4.2 reworded; H-1 reworded after its run", next: "your read of its contract; H-3 walked again" }}' -f (Day $M 0)),
    ('  gamma:      {{ stage: design, edits: open, path: gamma, changed: {0}, what: "A new part: its three pages never read", last: "its pages written", next: "your first read" }}' -f (Day $M 0)),
    ('  tool_one:   {{ stage: design, edits: open, path: tools/one, changed: {0}, what: "The first of the three tools" }}' -f (Day $M 0)),
    ('  tool_two:   {{ stage: design, edits: open, path: tools/two, changed: {0}, what: "The second tool: its contract reworded since your ok" }}' -f (Day $M 0)),
    ('  tool_three: {{ stage: design, edits: open, path: tools/three, changed: {0}, what: "The third tool" }}' -f (Day $M 0)),
    ('  delta:      {{ stage: design, edits: open, path: delta, changed: {0}, what: "A part cut in pages: its frame at its root, two pages under specifications/, each with its three pages" }}' -f (Day $M 0)),
    ('  old:        {{ stage: parked, edits: open, path: old, changed: {0}, what: "A part set aside" }}' -f (Day $M 0)),
    ('  vendor:     {{ edits: ask, path: vendor, changed: {0}, what: "A vendor''s driver: not ours" }}' -f (Day $M 0))
)
function Road([string] $lines) {
    return @(
        '# The sample''s road, made by page/walk_sample.ps1: the same at each run, its dates counted back from the day of the run.',
        'name: Sample',
        'agent: the agent',
        'now:',
        ('  - {{ verb: Walk, line: "Walk the sample''s page", detail: "the page made by page/walk_sample.ps1", time: "10 min", since: {0} }}' -f (Day $M -7)),
        ('  - {{ verb: Decide, line: "Decide where beta goes next", detail: "its step H-3 failed", time: "5 min", since: {0} }}' -f (Day $M -7)),
        'pick:',
        '  - { file: beta/CONTRACT.md, why: "its promise C-4.2 changed since your ok" }',
        '  - { file: gamma/README.md, why: "never read" }',
        '  - { file: alpha/README.md, why: "done: you okayed it" }',
        'steps:',
        '  - state: done',
        '    step: "The sample''s first files"',
        ('    when: "{0}"' -f (Day $M -35)),
        '  - state: done',
        '    step: "The parts'' pages written"',
        ('    when: "{0}"' -f (Day $M -21)),
        '  - state: now',
        '    step: "The sample walked by hand"',
        ('    when: "{0} {1}"' -f (Day $M -7), [string] [char] 0x2013),
        '    yours: "walk the page on the sample"',
        '  - state: next',
        '    step: "Beta''s failed step fixed"',
        '  - state: next',
        '    step: "Gamma''s pages read"',
        '  - state: later',
        '    step: "Alpha validated"',
        '  - state: later',
        '    step: "The tools'' family released"',
        ('target: {{ date: {0}, lines: {1}, note: "the sample''s target: five hundred lines more in three weeks" }}' -f (Day $D 21), $lines),
        'sessions:',
        ('  - {{ at: "{0} 09", name: "The sample''s first session" }}' -f (Day $D -12)),
        'page_hide_paths: ["notes/"]'
    )
}

$betaContract = @('## 4. What beta promises', '', '- **C-4.1** Beta reads the sample''s table.', '- **C-4.2** Beta writes one file, whole or not at all.', '- **C-4.3** Beta says in words what it cannot read.')
$betaSteps = @('## By hand', '',
    '- [ ] **H-1** Beta reads the sample''s table.', '  1. Open the sample''s status.yaml.', '     - See: eight rows.',
    '- [ ] **H-2** Beta writes its file whole.', '  1. Run beta twice at once.', '     - See: one whole file.',
    '- [ ] **H-3** Beta names what it cannot read.', '  1. Break a row of the table.', '     - See: the row named by its line.', '')
function ToolContract([string] $who, [string] $intro) { return @('## 4. What the tool promises', '', $intro, '', ('- **C-4.1** The {0} tool does one thing.' -f $who), ('- **C-4.2** The {0} tool says when it cannot.' -f $who)) }

# c01: the first week, real lines
G @('init', '-q')
G @('symbolic-ref', 'HEAD', 'refs/heads/main')
Put '.walk-sample' @('made by page/walk_sample.ps1: this folder is removed and made again at each run')
Put '.gitignore' @('target/', '.walk-sample')
Put 'README.md' (@('# Sample', '', 'A made-up repository for the walk of the project page.', 'page/walk_sample.ps1 makes it again at each run, the same whatever the day.', '') + (Filler 'Line {0} of the sample''s README.' 5))
Put 'status.yaml' $status
Put 'road.yaml' (Road '0')
Put 'scripts/build.ps1' (Filler '# the build, step {0}' 40)
Put 'scripts/check.ps1' (Filler '# the check, step {0}' 30)
Put 'config/app.yaml' (Filler 'key{0}: value' 20)
Put 'guide/start.md' (@('# Start', '') + (Filler 'Line {0} of the guide''s start.' 48))
Put 'data/table.txt' (Filler 'row {0}' 15)
CommitAt (At $M -35 10) 'the sample''s first files'
# c02
Put 'scripts/deploy.ps1' (Filler '# the deploy, step {0}' 25)
Put 'guide/usage.md' (@('# Usage', '') + (Filler 'Line {0} of the guide''s usage.' 28))
CommitAt (At $M -33 11) 'the guide''s usage and a deploy script'
# c03, c04: the second week, the front arrives
Put 'front/index.html' (Filler '<p>line {0} of the front</p>' 60)
Put 'front/app.js' (Filler 'const a{0} = {0};' 80)
Put 'front/style.css' (Filler '.c{0} {{ margin: 0; }}' 40)
CommitAt (At $M -28 10) 'the front arrives'
Put 'front/menu.js' (Filler 'const m{0} = {0};' 30)
CommitAt (At $M -26 14) 'the front''s menu'
# c05: the fourth week, the parts' pages (the owner's marks dated the Monday after) and the vendor's driver
$ok = '{0}, ok' -f $markDay
Doc 'alpha/README.md' 'alpha --the sample''s finished part' $ok @('Alpha is the sample''s finished part: its three pages okayed, its two steps walked green.', '', 'Nothing here is real: page/walk_sample.ps1 makes it, the same at each run.')
Doc 'alpha/CONTRACT.md' 'alpha --contract' $ok @('## 4. What alpha promises', '', '- **C-4.1** Alpha says one thing and does it.', '- **C-4.2** Alpha changes nothing outside its folder.')
Doc 'alpha/VALIDATION.md' 'alpha --validation' $ok (@('## By hand', '',
    '- [ ] **H-1** Alpha says its one thing.', '  1. Open alpha''s README.', '     - See: one paragraph.',
    '- [ ] **H-2** Alpha writes nothing outside its folder.', '  1. Run the sample''s gate.', '     - See: green.', '') + $runLog + @(('| {0} | the owner | all | green | |' -f (Day $M -15))))
Doc 'beta/README.md' 'beta --the part under way' $ok @('Beta is the part under way: a promise changed since your ok, your note answered, one step failed.', '', 'What it keeps: nothing outside the sample.')
Doc 'beta/CONTRACT.md' 'beta --contract' $ok $betaContract
Doc 'beta/VALIDATION.md' 'beta --validation' 'not yet' ($betaSteps + $runLog)
Doc 'gamma/README.md' 'gamma --a new part' 'not yet' @('Gamma is a new part: its three pages never read.')
Doc 'gamma/CONTRACT.md' 'gamma --contract' 'not yet' @('## 4. What gamma promises', '', '- **C-4.1** Gamma waits for your first read.')
Doc 'gamma/VALIDATION.md' 'gamma --validation' 'not yet' (@('## By hand', '', '- [ ] **H-1** Gamma shows its one page.', '  1. Open gamma''s README.', '     - See: one line.', '') + $runLog)
foreach ($t in @(@('one', 'first'), @('two', 'second'), @('three', 'third'))) {
    Doc ('tools/{0}/README.md' -f $t[0]) ('tool_{0} --the {1} tool' -f $t[0], $t[1]) $ok @(('The {0} of the three tools under tools/: a family on the page.' -f $t[1]))
    Doc ('tools/{0}/CONTRACT.md' -f $t[0]) ('tool_{0} --contract' -f $t[0]) $ok (ToolContract $t[1] 'The tool''s promises, one line each.')
    Doc ('tools/{0}/VALIDATION.md' -f $t[0]) ('tool_{0} --validation' -f $t[0]) $ok @('No step by hand yet.')
}
# delta, a part cut in pages: its frame at its root (no clause of its own), two pages under specifications/, each with
# its three pages; the second page's contract never read, its step never run
Doc 'delta/README.md' 'delta --a part cut in pages' $ok @('Delta is one piece of code whose promises are cut in two pages, under specifications/.')
Doc 'delta/CONTRACT.md' 'delta --contract' $ok @('## 1. Role', '', 'Delta reads the sample''s table and writes one file. Its promises are in two pages:', '',
    '- specifications/reading: what delta reads (sections 10 to 19)', '- specifications/writing: what delta writes (sections 20 to 29)')
Doc 'delta/VALIDATION.md' 'delta --validation' $ok (@('## By hand', '',
    '- [ ] **H-001** Delta runs as a whole.', '  1. Run the sample''s gate.', '     - See: green.', '') + $runLog + @(('| {0} | the owner | H-001 | green | |' -f (Day $M -15))))
Doc 'delta/specifications/reading/README.md' 'delta, reading --the map' $ok @('The files that read the table.')
Doc 'delta/specifications/reading/CONTRACT.md' 'delta, reading --contract' $ok @('## 10. Role', '', 'What delta reads.', '', '## 11. What delta reads', '',
    '- **C-11.1** Delta reads every row of the sample''s table.', '- **C-11.2** Delta names a row it cannot read.')
Doc 'delta/specifications/reading/VALIDATION.md' 'delta, reading --validation' $ok (@('## By hand', '',
    '- [ ] **H-101** Delta reads the table.', '  1. Open the sample''s status.yaml.', '     - See: every row.', '') + $runLog + @(('| {0} | the owner | H-101 | green | |' -f (Day $M -15))))
Doc 'delta/specifications/writing/README.md' 'delta, writing --the map' $ok @('The file that writes.')
Doc 'delta/specifications/writing/CONTRACT.md' 'delta, writing --contract' 'not yet' @('## 20. Role', '', 'What delta writes.', '', '## 21. What delta writes', '',
    '- **C-21.1** Delta writes one file, whole or not at all.', '- **C-21.2** Delta writes nothing outside its folder.', '- **C-21.3** Delta says the file it wrote.')
Doc 'delta/specifications/writing/VALIDATION.md' 'delta, writing --validation' $ok (@('## By hand', '',
    '- [ ] **H-201** Delta writes its file whole.', '  1. Run delta twice at once.', '     - See: one whole file.', '') + $runLog)
Doc 'old/README.md' 'old --a part set aside' 'not yet' @('Old is parked: it waits for nothing and counts in nothing.')
Put 'vendor/driver.c' (Filler 'int vendor_reg_{0};' 120)
Put 'vendor/driver.h' (Filler 'extern int vendor_reg_{0};' 30)
CommitAt (At $M -21 10) 'the parts'' pages, and the vendor''s driver'
# c06: a plan in the guide, moved into the hidden notes/ two weeks later
Put 'guide/old-plan.md' (@('# An old plan', '') + (Filler 'Line {0} of the old plan.' 38))
CommitAt (At $M -19 10) 'an old plan in the guide'
# c07: the day of the marks, at 16:00, an hour after the owner's 15:00 mark of beta's contract: C-4.2 reworded
$betaContract[3] = '- **C-4.2** Beta writes one file, whole or not at all, and names it.'
Doc 'beta/CONTRACT.md' 'beta --contract' $ok $betaContract
CommitAt (At $M -14 16) 'beta''s C-4.2 reworded'
# c08: an answer under the owner's note in beta's README (the notes are no part of the text compared)
Doc 'beta/README.md' 'beta --the part under way' $ok @('Beta is the part under way: a promise changed since your ok, your note answered, one step failed.',
    '// what does beta keep once the walk ends?', '// agent: nothing: the sample is made again at each run, the real repository never touched.', '', 'What it keeps: nothing outside the sample.')
CommitAt (At $M -12 10) 'an answer to the owner''s note in beta''s README'
# c09 to c11: the fifth week
New-Item -ItemType Directory -Path (Join-Path $dest 'notes') -Force | Out-Null
G @('mv', 'guide/old-plan.md', 'notes/old-plan.md')
CommitAt (At $M -7 10) 'the old plan moved into notes/'
$betaSteps[4] = '     - See: eight rows, one a line.'
Doc 'beta/VALIDATION.md' 'beta --validation' 'not yet' ($betaSteps + $runLog + @(('| {0} | the owner | H-1 | green | |' -f (Day $M -13)), ('| {0} | the owner | H-3 | failed, the row not named | |' -f (Day $M -10))))
CommitAt (At $M -6 10) 'beta''s walk recorded, its H-1 reworded after its run'
Doc 'tools/two/CONTRACT.md' 'tool_two --contract' $ok (ToolContract 'second' 'The second tool''s promises, one line each.')
CommitAt (At $M -5 10) 'tool_two''s contract reworded'
# c12: this week, ten lines of front; the road's target written at the tree's lines plus 500
Put 'front/app.js' (Filler 'const a{0} = {0};' 90)
$total = 0
foreach ($f in @(& git.exe -C $dest -c core.quotepath=off ls-files)) {
    if ($f -like 'vendor/*' -or $f -like 'notes/*') { continue }
    $total += ([IO.File]::ReadAllLines((Join-Path $dest $f))).Length
}
Put 'road.yaml' (Road ([string] ($total + 500)))
CommitAt (At $M 0 9) 'this week''s work'

# -- the sample's target/: the reader's record, the gate's run, the token logs --------------------------------
# the hour of the owner's mark on beta's contract: 15:00, an hour before C-4.2 was reworded
Put 'target/reading.json' @(('{{"version":1,"docs":{{"beta/CONTRACT.md":{{"marked":"{0}T15:00:00{1}"}}}}}}' -f $markDay, $offset))
Put 'target/gate.json' @(('{{"state":"green","at":"{0} 18:00","seconds":372,"steps":[{{"name":"the sample''s checks","state":"green","seconds":372}}],"tests":"sample 12 checks"}}' -f (Day $D -1)))
# Six days of tokens, in cents: each a session of the thread's messages (fable-5-2), three passes (opus-5-5) among them.
# A cent is 100 tokens in, 500 written to the cache, 10,000 read from it and 80 out.
$plan = @(
    @(-12, @(@('09:00', $false, 100), @('09:30', $true, 100), @('10:00', $false, 200))),
    @(-9, @(@('14:00', $false, 200), @('14:45', $false, 200))),
    @(-6, @(@('10:00', $false, 150), @('10:30', $false, 150))),
    @(-4, @(, @('20:00', $false, 300))),
    @(-2, @(@('09:00', $false, 100), @('09:20', $false, 200))),
    @(0, @(@('09:00', $false, 100), @('09:20', $true, 60), @('09:45', $true, 40), @('10:10', $false, 100)))
)
$passes = @(@(-12, '09:35', 'set the sample''s table', 100, 25), @(0, '09:25', 'build the walk''s sample', 60, 12), @(0, '09:50', 'check the walk''s sample', 40, 8))
function Usd([int] $c) { return ([double] $c / 100).ToString('0.00', $inv) }
$rows = @(); $minutes = @(); $messages = 0
foreach ($p in $plan) {
    $dd = Day $D $p[0]
    foreach ($pass in @($false, $true)) {
        $c = 0; $n = 0
        foreach ($e in $p[1]) {
            if ($e[1] -ne $pass) { continue }
            $k = $(if ($pass) { 2 } else { 3 })
            $c += $e[2]; $n += $k
            $minutes += ('["{0} {1}",{2},{3},{4},{5},{6},{7},{8}]' -f $dd, $e[0], $pass.ToString().ToLowerInvariant(), $k, (100 * $e[2]), (500 * $e[2]), (10000 * $e[2]), (80 * $e[2]), (Usd $e[2]))
        }
        if (-not $c) { continue }
        $messages += $n
        $model = $(if ($pass) { 'opus-5-5' } else { 'fable-5-2' })
        $rows += ('{{"day":"{0}","project":"Sample","model":"{1}","messages":{2},"input":{3},"cache_write":{4},"cache_read":{5},"output":{6},"cost_usd":{7},"here":true,"pass":{8}}}' -f $dd, $model, $n, (100 * $c), (500 * $c), (10000 * $c), (80 * $c), (Usd $c), $pass.ToString().ToLowerInvariant())
    }
}
$generated = '{0} 10:15' -f (Day $D 0)
Put 'target/usage.json' @(('{{"generated":"{0}","transcripts":true,"since":"{1}","days":6,"sessions":6,"rates_read":"{2}","rates":{{}},"unpriced":[],"rows":[{3}],"minutes":[{4}],"totals":{{"messages":{5},"all":{6},"output":{7},"cache_read":{8},"cost_usd":20.00}},"totals_here":{{"messages":{5}}}}}' -f
    $generated, (Day $D -12), (Day $D 0), ($rows -join ','), ($minutes -join ','), $messages, (10680 * 2000), (80 * 2000), (10000 * 2000)))
$prows = @()
foreach ($x in $passes) {
    $prows += ('{{"ended":"{0} {1}","project":"Sample","pass":"{2}","model":"opus","minutes":{3},"tokens":{4},"tool_calls":12,"here":true,"in":{5},"cache_write":{6},"cache_read":{7},"out":{8},"usd":{9}}}' -f
        (Day $D $x[0]), $x[1], $x[2], $x[4], (10680 * $x[3]), (100 * $x[3]), (500 * $x[3]), (10000 * $x[3]), (80 * $x[3]), (Usd $x[3]))
}
Put 'target/passes.json' @(('{{"generated":"{0}","transcripts":true,"rates_read":"{1}","unpriced":[],"skipped":0,"rows":[{2}],"totals":{{"passes":3,"minutes":45,"tokens":{3}}}}}' -f $generated, (Day $D 0), ($prows -join ','), (10680 * 200)))

# -- its page, by the generator beside this script ---------------------------------------------------------------
$said = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'project_view.ps1') -Json -Html -NoTokens -Root $dest | ForEach-Object { "$_" })
$code = $LASTEXITCODE
$page = Join-Path $dest 'target\project_page.html'
if ($code -ne 0 -or -not (Test-Path -LiteralPath $page)) { Write-Host ('walk_sample: the generator failed (exit {0}): {1}' -f $code, ($said -join ' | ')); exit 1 }
foreach ($l in $said) { if ($l -notmatch '\\target\\project_(view\.json|page\.html)') { Write-Host $l } }
if ($Open) { Start-Process $page }
Write-Host $page
exit 0
