<#
.SYNOPSIS
    The page's checks: the areas read off a project, the files left out of the counts, the rates' alias and the
    unpriced warning, the colour check. Run by the gate (method/gate/verify.ps1).

.DESCRIPTION
    Every fixture is made under target/test_page-<process id>/ of the repository this
    script sits in (a throwaway git repository, a throwaway home with one transcript), never a real folder; two runs at
    once keep their fixtures apart, and a green run takes its folder away. Prints one line a failed check, then
    "page: ALL GREEN (n checks)" or "page: n of m checks failed".

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File page/test_page.ps1

.NOTES
    Windows PowerShell 5.1 compatible. Writes under target/test_page/ only. Exit 0 all green, else 1.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)
$base = Join-Path $root ('target/test_page-{0}' -f $PID)
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
New-Item -ItemType Directory -Path $base | Out-Null
# The transcripts' folder follows CLAUDE_CONFIG_DIR when it is set: the checks that move the home take it away for
# their calls, and put it back.
$prevConfig = $env:CLAUDE_CONFIG_DIR
Remove-Item Env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue

$script:n = 0; $script:failed = 0
function Check([string] $name, [bool] $ok, [string] $got = '') {
    $script:n++
    if (-not $ok) { $script:failed++; Write-Host ("FAIL {0}{1}" -f $name, $(if ($got) { " (got: $got)" } else { '' })) }
}
function Put([string] $path, [string[]] $lines) {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [IO.File]::WriteAllText($path, (($lines -join "`n") + "`n"), $utf8)
}
function Ext2([string] $p) { if ($p -match '\.([A-Za-z0-9]+)$') { return ('.' + $Matches[1].ToLowerInvariant()) }; return '' }
# A commit of everything in a throwaway repository, at a given hour (author and committer alike).
function CommitAt([string] $repo, [string] $when) {
    $env:GIT_AUTHOR_DATE = $when; $env:GIT_COMMITTER_DATE = $when
    $null = & git.exe -C $repo add -A 2>$null
    $null = & git.exe -C $repo -c user.name=fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false commit -q -m $when 2>$null
    Remove-Item Env:GIT_AUTHOR_DATE, Env:GIT_COMMITTER_DATE -ErrorAction SilentlyContinue
}
# A document with its review line. The middle dot by its code: the source stays ASCII.
$dot = [string] [char] 0x00B7
function Doc([string] $path, [string] $review, [string[]] $body) { Put $path (@('# a page', '', ('> written by a fixture 2026-11-01 ' + $dot + ' reviewed by the owner: ' + $review), '') + $body) }

# -- the globs, the areas, the files left out -------------------------------------------------------------------
. (Join-Path $PSScriptRoot 'areas.ps1')
$g = GlobRegex '*.md'
Check 'a glob without a slash matches the name anywhere' ((GlobMatch $g 'a/b/c.md') -and -not (GlobMatch $g 'a/b/c.mdx'))
$g = GlobRegex 'crates/**'
Check 'a folder glob matches under its folder from the root only' ((GlobMatch $g 'crates/x/src/lib.rs') -and -not (GlobMatch $g 'app/crates/x.txt'))
$g = GlobRegex 'src/**/*.rs'
Check '**/ matches zero or more folders' ((GlobMatch $g 'src/main.rs') -and (GlobMatch $g 'src/a/b/c.rs') -and -not (GlobMatch $g 'src/main.ts'))
$g = GlobRegex '**/target/**'
Check '**/target/** matches a target folder at any depth, not a longer name' ((GlobMatch $g 'target/x.rs') -and (GlobMatch $g 'crates/a/target/b') -and -not (GlobMatch $g 'targets/x'))

$fxAreas = Join-Path $base 'areas'
New-Item -ItemType Directory -Path $fxAreas | Out-Null
$a = ReadAreas $fxAreas
Check 'no road file: the default list' (($a.from -eq 'the default') -and ((@($a.list | ForEach-Object { $_.name }) -join ',') -eq 'rust,c,front,docs,yaml,scripts')) (@($a.list | ForEach-Object { $_.name }) -join ',')
Put (Join-Path $fxAreas 'road.yaml') @('note: "a road"', 'now:', '  - { line: "x", since: 2026-11-09 }')
Put (Join-Path $fxAreas 'docs/road.yaml') @('areas:', '  - { name: firmware, globs: ["fw/**", "*.c"] }')
$a = ReadAreas $fxAreas
Check 'road.yaml without the key: docs/road.yaml''s areas' (($a.from -eq 'docs/road.yaml') -and ((@($a.list | ForEach-Object { $_.name }) -join ',') -eq 'firmware')) ("{0} {1}" -f $a.from, (@($a.list | ForEach-Object { $_.name }) -join ','))
Put (Join-Path $fxAreas 'road.yaml') @('note: "a road"', 'areas:', '  - { name: data, globs: ["assets/**"] }  # the data', '  - { name: other, globs: ["x/**"] }', '  - { name: Total!, globs: ["y/**"] }', '  - { name: data, globs: ["z/**"] }', '  - { name: docs, globs: ["*.md", "*.txt"] }', '  - { name: empty, globs: [] }', 'now:', '  - { line: "x", since: 2026-11-09 }')
$a = ReadAreas $fxAreas
Check 'road.yaml''s areas in their order, other and the bad lines left out' (($a.from -eq 'road.yaml') -and ((@($a.list | ForEach-Object { $_.name }) -join ',') -eq 'data,docs')) ("{0} {1}" -f $a.from, (@($a.list | ForEach-Object { $_.name }) -join ','))
Check 'a bad name, a taken name and an area without glob each warned' (@($a.warnings).Count -eq 3) (@($a.warnings) -join ' | ')
Check 'an area keeps its globs' ((@($a.list)[1].globs -join ',') -eq '*.md,*.txt') (@($a.list)[1].globs -join ',')

$d = CompileAreas $defaultAreas
$want = [ordered]@{ 'crates/core/src/lib.rs' = 'rust'; 'app/src-tauri/src/main.rs' = 'rust'; 'Cargo.toml' = 'rust'; 'app/src/main.tsx' = 'front'
    'page/x.html' = 'front'; 'ext/lib/a.js' = 'front'; 'README.md' = 'docs'; 'a/b.json' = 'yaml'; 'x.ps1' = 'scripts'; 'assets/logo.bin' = 'other' }
$bad = @(); foreach ($k in $want.Keys) { $got = AreaOf $k $d; if ($got -ne $want[$k]) { $bad += "$k=$got" } }
Check 'the default areas: rust, front, docs, yaml, scripts, the rest other' ($bad.Count -eq 0) ($bad -join ', ')
$want = [ordered]@{ 'Core/Src/main.c' = 'c'; 'Core/Inc/main.H' = 'c'; 'Core/Startup/startup_stm32<fw-1>.S' = 'c'; 'lib/a.cpp' = 'c'; 'lib/a.hpp' = 'c'; 'STM32<fw-1>_FLASH.ld' = 'c'; 'tools/plot.py' = 'scripts' }
$bad = @(); foreach ($k in $want.Keys) { $got = AreaOf $k $d; if ($got -ne $want[$k]) { $bad += "$k=$got" } }
Check 'C and C++ sources, headers, start-up files and linker scripts are the kind c; python is a script' ($bad.Count -eq 0) ($bad -join ', ')
$bad = @(@('a/logo.svg', 'rec/run.jsonl', 'rec/flight.ulg', 'docs/spec.pdf', 'data/log.csv', 'fw.bin', 'fw.hex', 'a.zip') | Where-Object { (Ext2 $_) -notin $dataExtensions })
Check 'pictures, recordings, office files, archives and firmware images are data files' ($bad.Count -eq 0) ($bad -join ', ')
$h = ReadHide $fxAreas
Check 'no hide key: nothing hidden' ((@($h.kinds).Count -eq 0) -and (@($h.paths).Count -eq 0) -and ($h.from -eq '')) ("{0} {1}" -f (@($h.kinds) -join ','), (@($h.paths) -join ','))
$out = @('.claude/worktrees/agent-x/src/lib.rs', '.worktrees/a/b.md', 'target/debug/x.rs', 'app/node_modules/x/index.js', 'node_modules/y.js', 'ext/dist/a.js', 'Cargo.lock', 'app/package-lock.json', 'pnpm-lock.yaml', 'yarn.lock')
$bad = @($out | Where-Object { IsCounted $_ })
Check 'the worktrees, target, node_modules, dist and the lock files are left out' ($bad.Count -eq 0) ($bad -join ', ')
$in = @('src/lib.rs', 'docs/target.md', 'distance/a.rs', '.claude/commands/x.md', 'Cargo.toml', 'package.json')
$bad = @($in | Where-Object { -not (IsCounted $_) })
Check 'a file beside them is counted' ($bad.Count -eq 0) ($bad -join ', ')
Check 'a renamed numstat path reads as its new name' (((RenamedTo 'a/{b => c}/d.rs') -eq 'a/c/d.rs') -and ((RenamedTo 'old.md => new.md') -eq 'new.md') -and ((RenamedTo 'a/{ => n}/d.rs') -eq 'a/n/d.rs') -and ((RenamedTo 'x.md') -eq 'x.md')) ("{0} {1} {2}" -f (RenamedTo 'a/{b => c}/d.rs'), (RenamedTo 'old.md => new.md'), (RenamedTo 'a/{ => n}/d.rs'))
Check 'other''s folders: two levels, one, the root' (((FolderOf 'assets/big/x/y.bin') -eq 'assets/big/') -and ((FolderOf 'assets/y.bin') -eq 'assets/') -and ((FolderOf 'LICENSE') -eq '(the root)'))

# -- the tree of a throwaway repository, end to end --------------------------------------------------------------
$fx = Join-Path $base 'repo'
Put (Join-Path $fx 'crates/a/src/lib.rs') @('fn a() {}', 'fn b() {}', 'fn c() {}')
Put (Join-Path $fx 'app/src/main.ts') @('let a = 1;', 'let b = 2;')
Put (Join-Path $fx 'README.md') @('# a fixture')
Put (Join-Path $fx 'assets/big/data.txt') @('1', '2', '3', '4', '5')
Put (Join-Path $fx 'assets/small.txt') @('1')
Put (Join-Path $fx '.gitignore') @('ignored/')
Put (Join-Path $fx 'ignored/x.rs') @('1', '2', '3', '4', '5', '6', '7')
Put (Join-Path $fx 'node_modules/x/i.js') @('1', '2', '3', '4')
Put (Join-Path $fx 'dist/a.js') @('1', '2')
Put (Join-Path $fx 'Cargo.lock') @('1', '2', '3', '4', '5', '6', '7', '8', '9')
Put (Join-Path $fx '.claude/worktrees/w/a.rs') @('1', '2', '3')
Put (Join-Path $fx 'rec/run.jsonl') @('{"a":1}', '{"a":2}', '{"a":3}')
Put (Join-Path $fx 'img/logo.svg') @('<svg>', '</svg>')
$null = & git.exe -C $fx init -q 2>$null
$null = & git.exe -C $fx add -A 2>$null
$view = Join-Path $PSScriptRoot 'project_view.ps1'
function ViewOf([string] $repo) {
    $j = Join-Path $repo 'target/project_view.json'
    if (Test-Path -LiteralPath $j) { Remove-Item -LiteralPath $j -Force }
    $null = & powershell -NoProfile -ExecutionPolicy Bypass -File $view -Json -NoTokens -Root $repo 2>$null
    if (-not (Test-Path -LiteralPath $j)) { return $null }
    return (Get-Content -LiteralPath $j -Raw -Encoding UTF8 | ConvertFrom-Json)
}
# The method's review report on a repository, as data: the judge the page shows.
function ReportOf([string] $repo) {
    $l = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'method/checks/check_reviews.ps1') -Root $repo -Json 2>$null | ForEach-Object { "$_" } | Where-Object { $_.StartsWith('{') }) | Select-Object -Last 1
    if (-not $l) { return $null }
    try { return (ConvertFrom-Json -InputObject $l) } catch { return $null }
}
# Every entry of the report against the page's item: '' when each is shown as it is, else what differs.
function SameAsReport($view, $rep) {
    $items = @{}; foreach ($d in @($view.documents.items)) { $items[[string] $d.name] = $d }
    $bad = @()
    foreach ($e in @($rep.files)) {
        $d = $items[[string] $e.file]
        if (-not $d) { $bad += ('{0}: not on the page' -f $e.file); continue }
        $st = @{ 'reviewed' = 'reviewed'; 'changed since' = 'changed'; 'never reviewed' = 'never'; 'no line' = 'none' }[[string] $e.text]
        $mk = $(if ($e.mark -ne '-') { [string] $e.mark } else { '' })
        $hr = $(if ($e.date -and $e.since -eq 'hour') { "$($e.hour)".Substring(11, 5) } else { '' })
        $pr = [bool] ($e.clauses -and (@($e.clauses.added).Count + @($e.clauses.removed).Count + @($e.clauses.reworded).Count))
        $want = '{0}|{1}|{2}|{3}|{4}|{5}|{6}|{7}' -f $st, $mk, "$($e.date)", "$($e.change)", $hr, $(if ($e.date -and $e.base) { $e.since } else { '' }), [bool] $e.answered, $pr
        $got = '{0}|{1}|{2}|{3}|{4}|{5}|{6}|{7}' -f $d.state, "$($d.mark)", "$($d.date)", "$($d.change)", "$($d.hour)", "$($d.since)", [bool] $d.answer, [bool] $d.promise
        if ($got -cne $want) { $bad += ('{0}: {1} for {2}' -f $e.file, $got, $want) }
    }
    return ($bad -join '; ')
}
$v = ViewOf $fx
Check 'the generator ran on the throwaway repository' ($null -ne $v)
if ($v) {
    $t = $v.tree
    Check 'the default areas in the data, other last' (((@($v.areas) -join ',') -eq 'rust,c,front,docs,yaml,scripts,other') -and ($v.areas_from -eq 'the default')) (@($v.areas) -join ',')
    Check 'rust, front and docs counted by their globs' (($t.rust -eq 3) -and ($t.front -eq 2) -and ($t.docs -eq 1)) ("rust {0} front {1} docs {2}" -f $t.rust, $t.front, $t.docs)
    Check 'the ignored, the worktree, node_modules, dist, the lock file, a recording and a picture count no line' (($t.other -eq 7) -and ($t.total -eq 13)) ("other {0} total {1}" -f $t.other, $t.total)
    $top = @($t.other_top | ForEach-Object { '{0}={1}' -f $_[0], $_[1] }) -join ','
    Check 'other''s biggest folders, by lines' ($top -eq 'assets/big/=5,(the root)=1,assets/=1') $top
}
# the project's own areas: a key in road.yaml (left untracked: read, never counted)
Put (Join-Path $fx 'road.yaml') @('areas:', '  - { name: data, globs: ["assets/**"] }')
$v = ViewOf $fx
if ($v) {
    Check 'the project''s own areas replace the default' (((@($v.areas) -join ',') -eq 'data,other') -and ($v.areas_from -eq 'road.yaml') -and ($v.tree.data -eq 6) -and ($v.tree.other -eq 7)) ("{0} data {1} other {2}" -f (@($v.areas) -join ','), $v.tree.data, $v.tree.other)
} else { Check 'the generator ran with the project''s areas' $false }

# -- a firmware's tree: his C, the vendor's rows counted apart, the kinds and folders the road file hides ---------
$fw = Join-Path $base 'fw'
Put (Join-Path $fw 'status.yaml') @('parts:', '  app:    { stage: design, edits: open, path: Core }', '  hal:    { edits: ask, path: Drivers }',
    '  rtos:   { stage: "-", edits: ask, path: Middlewares/RTOS }', '  gen:    { stage: , edits: open, path: Gen }')
Put (Join-Path $fw 'Core/Src/main.c') @('int a;', 'int b;', 'int c;')
Put (Join-Path $fw 'Core/Inc/main.h') @('#pragma once', 'int a;')
Put (Join-Path $fw 'Gen/gen.c') @('int g;')
Put (Join-Path $fw 'Drivers/hal.c') @(1..10 | ForEach-Object { "int h$_;" })
Put (Join-Path $fw 'Drivers/hal.h') @(1..4 | ForEach-Object { "int k$_;" })
Put (Join-Path $fw 'Middlewares/RTOS/os.c') @(1..6 | ForEach-Object { "int o$_;" })
Put (Join-Path $fw 'docs/notes.md') @('# notes', 'a line')
Put (Join-Path $fw 'fixtures/a.txt') @('1', '2', '3', '4', '5')
Put (Join-Path $fw 'README.md') @('# fw')
$null = & git.exe -C $fw init -q 2>$null
$null = & git.exe -C $fw add -A 2>$null
$v = ViewOf $fw
if ($v) {
    $t = $v.tree
    Check 'his C is the kind c, a row with no stage and edits open is his' ($t.c -eq 6) ("c {0}" -f $t.c)
    $np = @($v.not_ours.paths | ForEach-Object { '{0}={1}' -f $_[0], $_[1] }) -join ','
    Check 'the rows with no stage and edits on ask are counted apart as not ours, out of every kind' (($v.not_ours.lines -eq 20) -and ($np -eq 'Drivers=14,Middlewares/RTOS=6')) ("{0} {1}" -f $v.not_ours.lines, $np)
    Check 'nothing hidden without the keys' ((@($v.hidden.kinds).Count -eq 0) -and (@($v.hidden.paths).Count -eq 0) -and ($t.docs -eq 3) -and ($t.other -eq 5)) ("docs {0} other {1}" -f $t.docs, $t.other)
} else { Check 'the generator ran on the firmware' $false }
Put (Join-Path $fw 'road.yaml') @('page_hide_kinds: [other, nosuch]', 'page_hide_paths: ["docs/"]')
$v = ViewOf $fw
if ($v) {
    $hk = @($v.hidden.kinds | ForEach-Object { '{0}={1}' -f $_[0], $_[1] }) -join ','
    $hp = @($v.hidden.paths | ForEach-Object { '{0}={1}' -f $_[0], $_[1] }) -join ','
    Check 'a hidden kind leaves the kinds and the bar, its lines named apart' ((@($v.areas) -notcontains 'other') -and ($null -eq $v.tree.other) -and ($hk -eq 'other=5')) ("{0} | {1}" -f (@($v.areas) -join ','), $hk)
    Check 'a hidden folder leaves its kind, its lines named apart' (($v.tree.docs -eq 1) -and ($hp -eq 'docs=2')) ("docs {0} | {1}" -f $v.tree.docs, $hp)
    Check 'a hidden kind the page does not have is named in the note' (@($v.areas_note | Where-Object { "$_" -match 'nosuch' }).Count -eq 1) (@($v.areas_note) -join ' | ')
} else { Check 'the generator ran with the hide keys' $false }

# -- what waits for the owner: his marks, their hour, the text since -----------------------------------------------
$mk = Join-Path $base 'marks'
Put (Join-Path $mk 'status.yaml') @('parts:', '  okay:    { stage: test, edits: locked, path: okay, changed: 2026-11-10 }',
    '  moved:   { stage: design, edits: open, path: moved, changed: 2026-11-12 }', '  nextday: { stage: design, edits: open, path: nextday, changed: 2026-11-11 }',
    '  sameday: { stage: design, edits: open, path: sameday, changed: 2026-11-10 }', '  stale:   { stage: design, edits: open, path: stale, changed: 2026-09-29, next: "the owner''s walk of H-1" }',
    '  fresh:   { stage: design, edits: open, path: fresh, changed: 2026-11-10 }', '  writer:  { stage: design, edits: open, path: writer, changed: 2026-11-12 }')
$checks = Join-Path $mk 'method/checks'
New-Item -ItemType Directory -Path $checks -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'method/checks/check_reviews.ps1') -Destination $checks
foreach ($pn in @('okay', 'moved', 'sameday', 'stale', 'writer')) { foreach ($dn in @('CONTRACT', 'README', 'VALIDATION')) { Doc (Join-Path $mk "$pn/$dn.md") '2026-11-10, ok' @("the $dn of $pn") } }
foreach ($pn in @('nextday', 'fresh')) { foreach ($dn in @('CONTRACT', 'README', 'VALIDATION')) { Doc (Join-Path $mk "$pn/$dn.md") 'not yet' @("the $dn of $pn") } }
$null = & git.exe -C $mk init -q 2>$null
CommitAt $mk '2026-11-10T10:00:00+01:00'
# a merge the afternoon of his 14:00 ok changes a promise
Doc (Join-Path $mk 'sameday/CONTRACT.md') '2026-11-10, ok' @('the CONTRACT of sameday', '- **C-4.9** a clause added after his ok')
CommitAt $mk '2026-11-10T16:00:00+01:00'
# his marks of the evening (21:00), committed the next morning: only the review lines change
foreach ($dn in @('CONTRACT', 'README', 'VALIDATION')) { Doc (Join-Path $mk "nextday/$dn.md") '2026-11-10, ok' @("the $dn of nextday", '// his note, kept as a thread') }
CommitAt $mk '2026-11-11T08:00:00+01:00'
# a real change two days after his ok
Doc (Join-Path $mk 'moved/CONTRACT.md') '2026-11-10, ok' @('the CONTRACT of moved, reworded')
# the writer's half of a review line reworded after his ok: the line is never the page
Put (Join-Path $mk 'writer/README.md') @('# a page', '', ('> written by another writer 2026-11-12 ' + $dot + ' reviewed by the owner: 2026-11-10, ok'), '', 'the README of writer')
CommitAt $mk '2026-11-12T09:00:00+01:00'
Put (Join-Path $mk 'target/reading.json') @('{"version":1,"docs":{"nextday/CONTRACT.md":{"marked":"2026-11-10T21:00:00+01:00"},"sameday/CONTRACT.md":{"marked":"2026-11-10T14:00:00+01:00"},"okay/README.md":{"marked":"2026-11-09T09:00:00+01:00"}}}')
$v = ViewOf $mk
if ($v) {
    $byName = @{}; foreach ($part in @($v.parts)) { $byName[$part.name] = $part }
    $W = { param($pn) (@($byName[$pn].waits | ForEach-Object { '{0}: {1}' -f $_.label, $_.why }) -join '; ') }
    Check 'three documents ok, unchanged and locked: no "needs you"' ($byName.okay -and @($byName.okay.waits).Count -eq 0) (& $W 'okay')
    Check 'a document changed since his ok: "needs you" naming it' (($byName.moved -and @($byName.moved.waits).Count -eq 1) -and (@($byName.moved.waits)[0].label -eq 'CONTRACT') -and (@($byName.moved.waits)[0].why -eq 'changed since your ok of 2026-11-10')) (& $W 'moved')
    # what waits is the review report's to judge (its cases: method/checks/test_reviews.ps1); the page shows it
    Check 'a page the report says changed since the hour of his ok: "needs you" naming it, with the hour' (($byName.sameday -and @($byName.sameday.waits).Count -eq 1) -and (@($byName.sameday.waits)[0].why -eq 'changed since your ok of 2026-11-10 14:00')) (& $W 'sameday')
    Check 'pages the report says unchanged since his marks: no "needs you"' ($byName.nextday -and @($byName.nextday.waits).Count -eq 0 -and $byName.writer -and @($byName.writer.waits).Count -eq 0) ('{0}; {1}' -f (& $W 'nextday'), (& $W 'writer'))
    Check 'a stale row alone: the grey line, no "needs you", even with a next naming the owner' ($byName.stale -and $byName.stale.stale -and @($byName.stale.waits).Count -eq 0 -and $byName.stale.needs) ("stale {0} waits {1} needs '{2}'" -f $byName.stale.stale, (& $W 'stale'), $byName.stale.needs)
    Check 'documents never read: "needs you" naming each, the three in their order' ((& $W 'fresh') -eq 'CONTRACT: never read; README: never read; VALIDATION: never read') (& $W 'fresh')
    Check 'the counts at the top: needs you and rows to refresh apart' (($v.summary.needs_you -eq 3) -and ($v.summary.rows_to_refresh -eq 1)) ("needs you {0}, rows to refresh {1}" -f $v.summary.needs_you, $v.summary.rows_to_refresh)
    $rv = ReportOf $mk
    Check 'each page as the review report judges it: its state, mark, day, hour and since as the report gives them' ($rv -and ((SameAsReport $v $rv) -eq '')) $(if ($rv) { SameAsReport $v $rv } else { 'no report' })
} else { Check 'the generator ran on the marks' $false }

# -- a table not ported yet: the stage once named desk is shown as test, and said once ------------------------------
$od = Join-Path $base 'olddesk'
Put (Join-Path $od 'status.yaml') @('parts:', '  first:  { stage: desk, edits: open, path: first }', '  second: { stage: desk, edits: ask, path: second }', '  third:  { stage: design, edits: open, path: third }')
Put (Join-Path $od 'first/README.md') @('# first')
$null = & git.exe -C $od init -q 2>$null
$null = & git.exe -C $od add -A 2>$null
$v = ViewOf $od
if ($v) {
    $st = @($v.parts | ForEach-Object { '{0}={1}' -f $_.name, $_.stage }) -join ','
    $said = @($v.warnings | Where-Object { "$_" -eq 'stage "desk" is now "test"' }).Count
    Check 'a row still at desk: shown in the test group, the warnings say it once' (($st -eq 'first=test,second=test,third=design') -and ($said -eq 1)) ("{0} | said {1}" -f $st, $said)
} else { Check 'the generator ran on a table still at desk' $false }

# -- the rates: the opus-5 alias, the unpriced warning -----------------------------------------------------------
. (Join-Path $PSScriptRoot 'rates.ps1')
Check 'a transcript id reduces to its key' (((ModelKey 'claude-opus-5') -eq 'opus-5') -and ((ModelKey 'claude-opus-5-20261101') -eq 'opus-5') -and ((ModelKey 'claude-opus-5-5-20261001') -eq 'opus-5-5'))
$row = [pscustomobject]@{ Model = 'opus-5'; Input = 1000000; CacheWrite = 1000000; CacheRead = 1000000; Output = 1000000 }
$c5 = CostOf $row; $row.Model = 'opus-5-5'; $c55 = CostOf $row
Check 'opus-5 and opus-5-5 each have their own rate' (($c5 -eq 40.5) -and ($c55 -eq 32.2)) ("{0} vs {1}" -f $c5, $c55)
$row.Model = 'fable-5-2'
Check 'fable-5-2 is priced: 8 in, 16 write, 0.20 read, 40 out' ((CostOf $row) -eq 64.2) ("{0}" -f (CostOf $row))
$row.Model = 'mystery-9'
Check 'a model without a rate costs 0 and is named' (((CostOf $row) -eq 0) -and $unpriced.ContainsKey('mystery-9'))

$home2 = Join-Path $base 'home'
$tl = '{{"type":"assistant","timestamp":"2026-11-09T10:0{0}:00.000Z","message":{{"id":"msg_{1}","model":"{2}","usage":{{"input_tokens":100000,"cache_creation_input_tokens":200000,"cache_read_input_tokens":300000,"output_tokens":400000}}}}}}'
Put (Join-Path $home2 '.claude/projects/C--software-fixture/s1.jsonl') @(($tl -f 1, 'A1', 'claude-opus-5'), ($tl -f 2, 'B2', 'claude-mystery-9'))
$usageRepo = Join-Path $base 'usage'
New-Item -ItemType Directory -Path $usageRepo | Out-Null
$prevHome = $env:USERPROFILE
$env:USERPROFILE = $home2
$lines = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'usage.ps1') -Quiet -Root $usageRepo 2>$null)
$env:USERPROFILE = $prevHome
Check 'usage.ps1 prints the warning line for an id without a rate' (@($lines | Where-Object { "$_" -eq 'rates: no rate for mystery-9, counted at $0' }).Count -eq 1) ($lines -join ' | ')
Check 'and none for an id it prices' (@($lines | Where-Object { "$_" -match 'no rate for opus' }).Count -eq 0) ($lines -join ' | ')
$u = $null; $uj = Join-Path $usageRepo 'target/usage.json'
if (Test-Path -LiteralPath $uj) { $u = Get-Content -LiteralPath $uj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'usage.json names the unpriced id and prices opus-5' ($u -and ((@($u.unpriced) -join ',') -eq 'mystery-9') -and (@($u.rows | Where-Object { $_.model -eq 'opus-5' -and $_.cost_usd -gt 0 }).Count -eq 1)) $(if ($u) { (@($u.unpriced) -join ',') } else { 'no usage.json' })

# -- the rates brought in from the pricing page: a made-up page, a copy of rates.ps1, never the network --------
$upd = Join-Path $PSScriptRoot 'update_rates.ps1'
$fu = Join-Path $base 'rates'
New-Item -ItemType Directory -Path $fu | Out-Null
$hdr = '| Model                    | Base input tokens | 5m cache writes | 1h cache writes | Cache hits and refreshes | Output tokens |'
$sep = '|--------------------------|-------------------|-----------------|-----------------|--------------------------|---------------|'
$good = @(
    '| Claude Fable 5.2         | $8 / MTok         | $10 / MTok      | $16 / MTok      | $0.20 / MTok<sup>1</sup> | $40 / MTok    |',
    '| Claude Mythos 5.2 ([limited availability](https://example.invalid/a)) | $8 / MTok | $10 / MTok | $16 / MTok | $0.20 / MTok | $40 / MTok |',
    '| Claude Opus 4.8          | $4 / MTok         | $5 / MTok       | $8 / MTok       | $0.50 / MTok             | $25 / MTok    |',
    '| Claude Sonnet 5          | $2 / MTok<sup>3</sup> | $2.50 / MTok | $4 / MTok      | $0.20 / MTok             | $10 / MTok<sup>3</sup> |',
    '| Claude Haiku 5.5 (for prompts up to 100,000 tokens) | $0.10 / MTok | $0.125 / MTok | $0.20 / MTok | $0.01 / MTok | $0.50 / MTok |',
    '| Claude Haiku 5.5 (for prompts over 100,000 tokens)  | $0.50 / MTok | $0.625 / MTok | $1 / MTok    | $0.05 / MTok | $2.50 / MTok |')
function PricingPage([string] $name, [string[]] $rows, [string] $header = $hdr, [string] $heading = '## Model pricing') {
    $p = Join-Path $fu $name
    Put $p (@('# Pricing', '', $heading, '', 'Prices per million tokens.', '', $header, $sep) + $rows + @('', '<sup>1</sup> a note.', '', 'Batch:', '', '| Model | Batch input | Batch output |', '|---|---|---|', '| Claude Opus 4.8 | $99 / MTok | $99 / MTok |', '', '## Other', '', $hdr, $sep, '| Claude Opus 4.8 | $1 / MTok | $1 / MTok | $1 / MTok | $1 / MTok | $1 / MTok |'))
    return $p
}
$pg = PricingPage 'good.md' $good
# a copy of rates.ps1, its header and functions as they are, its block a fixed one so the checks hold after a real write
$rc = Join-Path $fu 'rates.ps1'
$realL = @([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'rates.ps1'), $utf8) -split '\r?\n')
$rb = [array]::IndexOf($realL, ($realL | Where-Object { $_ -match '^# -- the rates: update_rates' } | Select-Object -First 1)); $re = [array]::IndexOf($realL, '# -- the rates: end --')
$fixBlock = @("`$ratesRead = '2026-11-01'", '$rates = [ordered]@{',
    "    'fable-5-2'  = [ordered]@{ input = 8.0;  cache_write = 16.0; cache_write_5m = 10.0; cache_read = 0.20; output = 40.0 }",
    "    'fable-5-1'  = [ordered]@{ input = 10.0; cache_write = 20.0; cache_read = 0.25; output = 50.0 }",
    "    'opus-5-5'   = [ordered]@{ input = 4.0;  cache_write = 8.0;  cache_write_5m = 5.0; cache_read = 0.20; output = 20.0 }",
    "    'opus-4-8'   = [ordered]@{ input = 5.0;  cache_write = 10.0; cache_write_5m = 5.0; cache_read = 0.50; output = 25.0 }",
    "    'sonnet-5'   = [ordered]@{ input = 2.0;  cache_write = 4.0;  cache_write_5m = 2.5; cache_read = 0.20; output = 10.0 }",
    "    'haiku-5-5'  = [ordered]@{ input = 0.10; cache_write = 0.20; cache_write_5m = 0.125; cache_read = 0.01; output = 0.50 }", '}')
Check 'the rates: rates.ps1 holds its two marker lines' (($rb -gt 0) -and ($re -gt $rb))
[IO.File]::WriteAllText($rc, ((@($realL[0..$rb]) + $fixBlock + @($realL[$re..($realL.Count - 1)])) -join "`r`n"), $utf8)
$ru = Join-Path $fu 'usage.json'
[IO.File]::WriteAllText($ru, '{"unpriced":["mythos-5-2","mystery-9"]}', $utf8)
$before = [IO.File]::ReadAllBytes($rc)
function SameBytes([string] $p) { return ([Convert]::ToBase64String([IO.File]::ReadAllBytes($p)) -eq [Convert]::ToBase64String($before)) }
$ul = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $pg -RatesFile $rc -Usage $ru 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE
$uj = $ul -join ' | '
Check 'the rates: a page name keyed as a transcript id reduces, its bracket dropped' (((ModelKey 'claude-opus-4-8') -eq 'opus-4-8') -and (@($ul | Where-Object { $_ -match '^\s+new\s+mythos-5-2\s' }).Count -eq 1)) $uj
Check 'the rates: the same, a changed price old then new, a model gone from the page, each said' ((@($ul | Where-Object { $_ -match '^\s+same\s+fable-5-2$' }).Count -eq 1) -and (@($ul | Where-Object { $_ -match '^\s+changed\s+opus-4-8\s+input 5\.0 -> 4\.0, cache_write 10\.0 -> 8\.0$' }).Count -eq 1) -and (@($ul | Where-Object { $_ -match '^\s+gone\s+opus-5-5\s' }).Count -eq 1)) $uj
Check 'the rates: Haiku 5.5 at its tier up to 100,000, the other skipped, the second table ignored' ((@($ul | Where-Object { $_ -match '^\s+same\s+haiku-5-5$' }).Count -eq 1) -and (@($ul | Where-Object { $_ -match '^pricing page: 5 models read, skipped: Claude Haiku 5\.5 \(for prompts over' }).Count -eq 1)) $uj
Check 'the rates: the unpriced ids of the last usage run, each said priced or not' ((@($ul | Where-Object { $_ -match '^\s+mythos-5-2\s+the page prices it now$' }).Count -eq 1) -and (@($ul | Where-Object { $_ -match '^\s+mystery-9\s+the page does not price it$' }).Count -eq 1)) $uj
Check 'the rates: without -Write it says how many would change and writes nothing' (($code -eq 0) -and ($ul[-1] -match '^2 would change .*-Write') -and (SameBytes $rc)) ("exit $code; " + $uj)
$wl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $pg -RatesFile $rc -Usage $ru -Write 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE
$oldL = @(([Text.Encoding]::UTF8.GetString($before)) -split "`r`n"); $newT = [IO.File]::ReadAllText($rc, $utf8); $newL = @($newT -split "`r`n")
$bm = [array]::IndexOf($oldL, ($oldL | Where-Object { $_ -match '^# -- the rates: update_rates' } | Select-Object -First 1)); $em = [array]::IndexOf($oldL, '# -- the rates: end --')
$bn = [array]::IndexOf($newL, $oldL[$bm]); $en = [array]::IndexOf($newL, '# -- the rates: end --')
$outside = ($bm -gt 0) -and ($bn -eq $bm) -and ((($oldL[0..($bm - 1)]) -join "`n") -eq (($newL[0..($bn - 1)]) -join "`n")) -and ((($oldL[($em + 1)..($oldL.Count - 1)]) -join "`n") -eq (($newL[($en + 1)..($newL.Count - 1)]) -join "`n"))
$wb = [IO.File]::ReadAllBytes($rc)
Check 'the rates: -Write changes only the block and the date, in the file''s own line endings, no BOM, no temporary file left' (($code -eq 0) -and $outside -and ($newT -match "`r`n\`$ratesRead = '$((Get-Date).ToString('yyyy-MM-dd'))'`r`n") -and -not ($newT -match "[^`r]`n") -and ($wb[0] -ne 0xEF) -and (@(Get-ChildItem -LiteralPath $fu -Filter '.tmp-rates-*' -Force).Count -eq 0) -and (@($wl | Where-Object { $_ -match "^the extension's copy" }).Count -eq 1)) ("exit $code; " + ($wl -join ' | '))
$priced = & {
    . $rc
    $r = [pscustomobject]@{ Model = 'opus-4-8'; Input = 1000000; CacheWrite = 1000000; CacheRead = 1000000; Output = 1000000 }
    $a = CostOf $r; $r.Model = 'mythos-5-2'; $m = CostOf $r; $r.Model = 'opus-5-5'; $g = CostOf $r; $r.Model = 'haiku-5-5'; $h = CostOf $r
    "{0}|{1}|{2}|{3}" -f $a, $m, $g, $h
}
Check 'the rates: the written file prices a changed row, a new row, a row gone from the page and Haiku''s low tier' ($priced -eq '37.5|64.2|32.2|0.81') "$priced"
Check 'the rates: the gone keys kept in a group of their own under a comment' ($newT -match "# No longer on the pricing page[^`r]*`r`n    'fable-5-1'") ($newL -join ' | ')
$before = [IO.File]::ReadAllBytes($rc)
$wl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $pg -RatesFile $rc -Usage $ru -Write 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE
Check 'the rates: a second -Write changes nothing more' (($code -eq 0) -and (SameBytes $rc) -and (@($wl | Where-Object { $_ -match 'nothing to write' }).Count -eq 1) -and (@($wl | Where-Object { $_ -match '^\s+(changed|new)\s' }).Count -eq 0)) ($wl -join ' | ')
$bad = [ordered]@{
    'no heading'      = (PricingPage 'b1.md' $good $hdr '## Prices')
    'five columns'    = (PricingPage 'b2.md' $good '| Model | Base input tokens | 5m cache writes | 1h cache writes | Output tokens |')
    'not a number'    = (PricingPage 'b3.md' (@($good[0..4]) + @('| Claude Opus 4.7 | Contact sales | $5 / MTok | $8 / MTok | $0.50 / MTok | $25 / MTok |')))
    'no key'          = (PricingPage 'b4.md' (@($good) + @('| Opus latest | $5 / MTok | $5 / MTok | $8 / MTok | $0.50 / MTok | $25 / MTok |')))
    'two rows'        = (PricingPage 'b5.md' (@($good) + @($good[2])))
    'four rows'       = (PricingPage 'b6.md' @($good[0..3]))
    'no file'         = (Join-Path $fu 'missing.md')
}
foreach ($k in $bad.Keys) {
    $bl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $bad[$k] -RatesFile $rc -Usage $ru -Write 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE
    Check ("the rates: a page refused ({0}), one line, exit 1, the file byte for byte" -f $k) (($code -eq 1) -and ($bl.Count -eq 1) -and ($bl[0] -match '^update_rates: refused, .*; rates\.ps1 unchanged$') -and (SameBytes $rc)) ("exit $code; " + ($bl -join ' | '))
}
$dg = PricingPage 'digits.md' (@($good) + @('| Claude Haiku 9 | $0.0125 / MTok | $0.015625 / MTok | $0.025 / MTok | $0.00125 / MTok | $0.0625 / MTok |'))
$dl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $dg -RatesFile $rc -Usage $ru 2>&1 | ForEach-Object { "$_" })
Check 'the rates: a price keeps every digit the page gives' (@($dl | Where-Object { $_ -match '^\s+new\s+haiku-9\s+input 0\.0125, write 0\.025, 5m write 0\.015625, read 0\.00125, output 0\.0625$' }).Count -eq 1) ($dl -join ' | ')
$nm = Join-Path $fu 'nomarks.ps1'
Put $nm @('$rates = [ordered]@{', '}')
$before = [IO.File]::ReadAllBytes($nm)
$bl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $pg -RatesFile $nm -Usage $ru -Write 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE
Check 'the rates: a rates file without its two marker lines refused, left as it was' (($code -eq 1) -and ($bl[0] -match 'marker lines') -and (SameBytes $nm)) ("exit $code; " + ($bl -join ' | '))

# -- the tokens of this project, and of the machine: two projects, a worktree of one, a project with none ----------
# A transcript folder is named after the path the session was opened in, every character but a letter or a digit "-".
function Folder([string] $p) { return [regex]::Replace($p, '[^A-Za-z0-9]', '-') }
$home3 = Join-Path $base 'home3'
$tokA = Join-Path $base 'tokA'; $tokC = Join-Path $base 'tokC'
foreach ($r in @($tokA, $tokC)) { New-Item -ItemType Directory -Path $r -Force | Out-Null; $null = & git.exe -C $r init -q 2>$null }
$note = '{{"type":"user","timestamp":"2026-11-09T11:0{0}:00.000Z","message":{{"role":"user","content":"<task-notification><task-id>t{0}</task-id><summary>Agent \"pass {0}\" finished</summary><usage><subagent_tokens>1000</subagent_tokens><tool_uses>3</tool_uses><duration_ms>120000</duration_ms></usage></task-notification>"}}}}'
Put (Join-Path $home3 ('.claude/projects/{0}/s1.jsonl' -f (Folder $tokA))) @(($tl -f 1, 'A1', 'claude-opus-5'), ($note -f 1))
Put (Join-Path $home3 ('.claude/projects/{0}--claude-worktrees-w1/s2.jsonl' -f (Folder $tokA))) @(($tl -f 2, 'W2', 'claude-opus-5'))
# a pass the thread launched: its own transcript under the session's subagents folder
Put (Join-Path $home3 ('.claude/projects/{0}/s1/subagents/agent-a1.jsonl' -f (Folder $tokA))) @(($tl -f 4, 'P4', 'claude-opus-5'))
Put (Join-Path $home3 '.claude/projects/C--elsewhere-beta/s3.jsonl') @(($tl -f 3, 'B3', 'claude-opus-5'), ($note -f 2))
$env:USERPROFILE = $home3
foreach ($r in @($tokA, $tokC)) {
    foreach ($s in @('usage.ps1', 'passes.ps1')) { $null = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot $s) -Quiet -Root $r -Out (Join-Path $r 'out') 2>$null }
}
$env:USERPROFILE = $prevHome
$ua = $null; $uj = Join-Path $tokA 'out/usage.json'; if (Test-Path -LiteralPath $uj) { $ua = Get-Content -LiteralPath $uj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'this project''s tokens: its folder and its worktree''s, the machine''s apart' ($ua -and $ua.totals_here.messages -eq 3 -and $ua.totals.messages -eq 4) $(if ($ua) { 'here {0} of {1}' -f $ua.totals_here.messages, $ua.totals.messages } else { 'no usage.json under -Out' })
$pr = @(); if ($ua) { $pr = @($ua.rows | Where-Object { $_.here } | ForEach-Object { '{0}:{1}' -f $_.pass, $_.messages }) }
Check 'the thread and its passes apart: a sub-agent''s own transcript is a pass, the thread''s files are not' (($pr -contains 'True:1') -and ($pr -contains 'False:2') -and $pr.Count -eq 2) ($pr -join ', ')
$pa = $null; $pj = Join-Path $tokA 'out/passes.json'; if (Test-Path -LiteralPath $pj) { $pa = Get-Content -LiteralPath $pj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'this project''s passes: the one its thread launched, the other project''s apart' ($pa -and @($pa.rows).Count -eq 2 -and (@($pa.rows | Where-Object { $_.here }) | ForEach-Object { $_.pass }) -eq 'pass 1') $(if ($pa) { @($pa.rows | ForEach-Object { '{0} here={1}' -f $_.pass, $_.here }) -join ', ' } else { 'no passes.json' })
$j = Join-Path $tokA 'out/project_view.json'
$null = & powershell -NoProfile -ExecutionPolicy Bypass -File $view -Json -NoTokens -Root $tokA -Out (Join-Path $tokA 'out') 2>$null
$va = $null; if (Test-Path -LiteralPath $j) { $va = Get-Content -LiteralPath $j -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'the page''s data: each row says whether it is a pass''s' ($va -and @($va.tokens.rows | Where-Object { $_[6] -eq $true -and $_[7] -eq $true }).Count -eq 1 -and @($va.tokens.rows | Where-Object { $_[6] -eq $true -and $_[7] -eq $false }).Count -ge 1) $(if ($va) { @($va.tokens.rows | ForEach-Object { '{0}/{1}' -f $_[6], $_[7] }) -join ', ' } else { 'no project_view.json' })
Check 'the page''s data: each row and pass says whether it is this project''s, the default view''s rows' ($va -and $va.tokens.scoped -and $va.tokens.here_messages -eq 3 -and @($va.tokens.rows | Where-Object { $_[6] -eq $true }).Count -ge 1 -and @($va.tokens.rows | Where-Object { $_[6] -eq $false }).Count -ge 1 -and @($va.tokens.passes | Where-Object { $_[8] -eq $true }).Count -eq 1) $(if ($va) { 'scoped {0} here {1}' -f $va.tokens.scoped, $va.tokens.here_messages } else { 'no project_view.json under -Out' })
Check '-Out writes nothing in the repository read' (-not (Test-Path -LiteralPath (Join-Path $tokA 'target'))) 'a target/ in the repository'
$uc = $null; $uj = Join-Path $tokC 'out/usage.json'; if (Test-Path -LiteralPath $uj) { $uc = Get-Content -LiteralPath $uj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'a project with no transcript: none of its own, the machine''s still there' ($uc -and $uc.totals_here.messages -eq 0 -and $uc.totals.messages -eq 4) $(if ($uc) { 'here {0} of {1}' -f $uc.totals_here.messages, $uc.totals.messages } else { 'no usage.json' })

# -- the page in four tabs: the head's figures, what waits, the steps owed, parked and not ours ----------------------
$tb = Join-Path $base 'tabs'
Put (Join-Path $tb 'status.yaml') @('parts:',
    '  five:    { stage: design, edits: open, path: five, next: "the owner''s read" }', '  eight:   { stage: design, edits: open, path: eight }',
    '  runa:    { stage: design, edits: open, path: runa }', '  runall:  { stage: test, edits: locked, path: runall }',
    '  runsome: { stage: design, edits: open, path: runsome }', '  runnone: { stage: design, edits: open, path: runnone }',
    '  nolog:   { stage: design, edits: open, path: nolog }', '  nosteps: { stage: design, edits: open, path: nosteps }',
    '  noval:   { stage: design, edits: open, path: noval }', '  sleep:   { stage: parked, edits: open, path: sleep }',
    '  vendor:  { edits: ask, path: vendor }')
$tchecks = Join-Path $tb 'method/checks'
New-Item -ItemType Directory -Path $tchecks -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'method/checks/check_reviews.ps1') -Destination $tchecks
foreach ($dn in @('CONTRACT', 'README', 'VALIDATION', 'a', 'b')) { Doc (Join-Path $tb "five/$dn.md") 'not yet' @("the $dn of five") }
foreach ($dn in @('CONTRACT', 'README', 'VALIDATION', 'a', 'b', 'c', 'd', 'e')) { Doc (Join-Path $tb "eight/$dn.md") 'not yet' @("the $dn of eight") }
foreach ($dn in @('CONTRACT', 'README', 'VALIDATION')) { Doc (Join-Path $tb "sleep/$dn.md") 'not yet' @("the $dn of sleep") }
Doc (Join-Path $tb 'vendor/README.md') 'not yet' @('their drop')
$log = @('## 5. Run log', '', '| Date | Who | Steps | Verdict | Notes |', '|---|---|---|---|---|')
function Steps([string[]] $ids) { $o = @('## 4. By hand', ''); foreach ($i in $ids) { $o += ('- [ ] **{0}** the step {0}' -f $i); $o += '  - Do: a thing'; $o += '  - See: a line'; $o += '  - Proves: C-4.1: a reason' }; return $o }
$runa = (Steps @('H-1', 'H-2', 'H-3', 'H-4')) + @('  - Waits on: an adapter, gone since its run') + (Steps @('H-5')) + @('  - waits on: a **board**') + (Steps @('H-6')) + @('') + $log +
    @('| 2026-11-02 | the owner | H-1 to H-3 | green | |', '| 2026-11-03 | the owner | H-2 | red, the line missing | |', '| 2026-11-04 | the owner | H-4 | ok | |')
foreach ($pn in @('runa', 'runall', 'runsome', 'runnone', 'nolog', 'nosteps')) { foreach ($dn in @('CONTRACT', 'README')) { Doc (Join-Path $tb "$pn/$dn.md") '2026-11-20, ok' @("the $dn of $pn") } }
Doc (Join-Path $tb 'runa/VALIDATION.md') '2026-11-20, ok' $runa
Doc (Join-Path $tb 'runall/VALIDATION.md') '2026-11-20, ok' ((Steps @('H-1', 'R-1')) + @('') + $log + @('| 2026-11-05 | the owner | all | ok, as written | |'))
Doc (Join-Path $tb 'runsome/VALIDATION.md') '2026-11-20, ok' ((Steps @('H-1', 'H-2', 'H-3', 'H-4')) + @('') + $log + @('| 2026-11-05 | a build pass | H-1 by script, the walk waits | green, the walk waits for the owner | |'))
Doc (Join-Path $tb 'runnone/VALIDATION.md') '2026-11-20, ok' ((Steps @('H-1', 'H-2')) + @('') + $log)
Doc (Join-Path $tb 'nolog/VALIDATION.md') '2026-11-20, ok' (Steps @('H-1'))
Doc (Join-Path $tb 'nosteps/VALIDATION.md') '2026-11-20, ok' (@('## 4. By hand', '', 'none', '') + $log)
Put (Join-Path $tb 'noval/README.md') @('# noval')
Doc (Join-Path $tb 'sleep/VALIDATION.md') 'not yet' (Steps @('H-1'))
# the road file's now: a line with its verb, detail and time (a comma and a key inside its quoted words), a bare verb,
# and a line with none of them
Put (Join-Path $tb 'road.yaml') @('# a road', 'now:',
    '  - { verb: Read, line: "Your notes, answered, time: never a key", detail: "five - its contract first", time: "5 min", since: 2026-11-19 }',
    '  - { line: "a line with nothing more", since: 2026-11-18 }', '  - { verb: Ponder, line: "a word of its own" }', '  - { line: "a fourth line, never shown" }', 'steps:', '  - state: now', '    step: "the step"')
$null = & git.exe -C $tb init -q 2>$null
CommitAt $tb '2026-11-19T10:00:00+01:00'
# the branches: one merged here, one merged on another machine and brought in by a merge of that side, one not merged
# with no worktree, one just started in its worktree
function G([string[]] $a) { $null = & git.exe -C $tb -c user.name=fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false @a 2>$null }
function MergeAt([string] $when, [string] $branch, [string] $msg) { $env:GIT_AUTHOR_DATE = $when; $env:GIT_COMMITTER_DATE = $when; G @('merge', '-q', '--no-ff', '-m', $msg, $branch); Remove-Item Env:GIT_AUTHOR_DATE, Env:GIT_COMMITTER_DATE -ErrorAction SilentlyContinue }
$main = [string] (& git.exe -C $tb rev-parse --abbrev-ref HEAD 2>$null)
G @('checkout', '-q', '-b', 'agent/done'); Put (Join-Path $tb 'scratch/done.txt') @('done'); CommitAt $tb '2026-11-19T11:00:00+01:00'
G @('checkout', '-q', $main); MergeAt '2026-11-19T11:30:00+01:00' 'agent/done' 'merge agent/done: the done pass (its words), and more; the rest'
G @('checkout', '-q', '-b', 'far'); G @('checkout', '-q', '-b', 'agent/far'); Put (Join-Path $tb 'scratch/far.txt') @('far'); CommitAt $tb '2026-11-19T12:00:00+01:00'
G @('checkout', '-q', 'far'); MergeAt '2026-11-19T12:30:00+01:00' 'agent/far' 'merge agent/far: the far pass, merged on the other side'
G @('checkout', '-q', $main); Put (Join-Path $tb 'scratch/here.txt') @('here'); CommitAt $tb '2026-11-19T13:00:00+01:00'
MergeAt '2026-11-19T14:00:00+01:00' 'far' 'merge origin/main: the other side''s work'
G @('checkout', '-q', '-b', 'agent/wait'); Put (Join-Path $tb 'scratch/wait.txt') @('wait'); CommitAt $tb '2026-11-19T15:00:00+01:00'
G @('checkout', '-q', $main)
G @('worktree', 'add', '-q', '-b', 'agent/run', (Join-Path $base 'tabs-run'), 'HEAD')
$v = ViewOf $tb
if ($v) {
    $P = @{}; foreach ($part in @($v.parts)) { $P[$part.name] = $part }
    $s = $v.summary
    Check 'the head: pages waiting for his read and their parts, parked and not ours left out' (($s.pages_waiting -eq 13) -and ($s.parts_waiting -eq 2)) ("{0} pages in {1} parts" -f $s.pages_waiting, $s.parts_waiting)
    Check 'the head: steps still owed and their parts, a page with no run log owing none' (($s.steps_owed -eq 8) -and ($s.parts_owed -eq 3)) ("{0} steps in {1} parts" -f $s.steps_owed, $s.parts_owed)
    $bn = @($v.branches | ForEach-Object { '{0}={1}' -f $_.name, $_.state }) -join ','
    Check 'in flight: a pass just started in its worktree, a branch not merged; the merged ones gone' (($bn -eq 'agent/run=running,agent/wait=waiting') -and ($s.running -eq 1) -and ($s.to_merge -eq 1)) ("{0}; running {1}, to merge {2}" -f $bn, $s.running, $s.to_merge)
    $mg = @($v.merges | ForEach-Object { '{0} {1}: {2}' -f $_.date, $_.branch, $_.line }) -join ' | '
    Check 'the last merges: a pass merged on another machine and brought in counts, each its first clause' ($mg -eq '2026-11-19 agent/far: the far pass | 2026-11-19 agent/done: the done pass') $mg
    $nw = @($v.now)
    Check 'now: three lines at most, a verb, its detail and time read, a key inside quoted words left alone' (($nw.Count -eq 3) -and ($nw[0].verb -eq 'Read') -and ($nw[0].line -eq 'Your notes, answered, time: never a key') -and ($nw[0].detail -eq 'five - its contract first') -and ($nw[0].time -eq '5 min') -and ($nw[0].since -eq '2026-11-19')) $(if ($nw.Count) { '{0} | {1} | {2} | {3} | {4}' -f $nw.Count, $nw[0].verb, $nw[0].line, $nw[0].detail, $nw[0].time } else { 'none' })
    Check 'now: a line with no verb still reads, a verb of its own kept as written' (($nw[1].line -eq 'a line with nothing more') -and ($nw[1].verb -eq '') -and ($nw[1].time -eq '') -and ($nw[2].verb -eq 'Ponder') -and ($nw[2].since -eq '')) $(if ($nw.Count -ge 3) { "'{0}' '{1}' '{2}'" -f $nw[1].verb, $nw[2].verb, $nw[2].since } else { 'fewer lines' })
    Check 'five and eight waiting pages, each part with all of them' ((@($P.five.waits).Count -eq 5) -and (@($P.eight.waits).Count -eq 8) -and (@($P.eight.waits | Where-Object { $_.why -eq 'never read' }).Count -eq 8)) ("five {0}, eight {1}" -f @($P.five.waits).Count, @($P.eight.waits).Count)
    Check 'a parked part: quiet, nothing waiting, no badge' (($P.sleep.quiet -eq 'parked') -and (@($P.sleep.waits).Count -eq 0) -and ($s.needs_you -eq 2)) ("quiet '{0}' waits {1} needs you {2}" -f $P.sleep.quiet, @($P.sleep.waits).Count, $s.needs_you)
    Check 'a row with no stage and edits on ask: not ours, quiet' (($P.vendor.quiet -eq 'not ours') -and (@($P.vendor.waits).Count -eq 0)) ("quiet '{0}'" -f $P.vendor.quiet)
    $st = @{}; foreach ($x in @($P.runa.validation.steps)) { $st[$x.id] = $x }
    Check 'a range H-1 to H-3 run green: each step good' (($st['H-1'].run -eq 'good') -and ($st['H-3'].run -eq 'good')) ("H-1 {0} H-3 {1}" -f $st['H-1'].run, $st['H-3'].run)
    Check 'a step whose latest row is red: failed, with its date' (($st['H-2'].run -eq 'failed') -and ($st['H-2'].date -eq '2026-11-03')) ("{0} {1}" -f $st['H-2'].run, $st['H-2'].date)
    Check 'a step never run: owed, no run' (($st['H-6'].run -eq '') -and ($P.runa.validation.owed -eq 3)) ("H-6 '{0}', owed {1}" -f $st['H-6'].run, $P.runa.validation.owed)
    Check 'an owed step with a Waits on line keeps it, its marks stripped; one without has none' (($st['H-5'].waits -eq 'a board') -and ($st['H-6'].waits -eq '')) ("H-5 '{0}' H-6 '{1}'" -f $st['H-5'].waits, $st['H-6'].waits)
    Check 'a run step that still carries a Waits on line: not shown' (($st['H-4'].run -eq 'good') -and ($st['H-4'].waits -eq '')) ("H-4 {0} '{1}'" -f $st['H-4'].run, $st['H-4'].waits)
    $words = @('runa', 'runall', 'runsome', 'runnone', 'nolog', 'nosteps', 'noval') | ForEach-Object { '{0}={1}' -f $_, $P[$_].validation.word }
    Check 'the Parts row''s words for each run: failed, all run, n of m, nothing run, no run log, no steps, no page' (($words -join ',') -eq 'runa=1 failed,runall=all run 2026-11-05,runsome=1 of 4 run,runnone=nothing run,nolog=no run log,nosteps=no steps,noval=no validation page') ($words -join ',')
    $ya = $P.runa.yours
    Check 'next for you: a step that failed, to walk again with its day, before a step never run' (($ya.kind -eq 'again') -and ($ya.step -eq 'H-2') -and ($ya.why -eq 'failed') -and ($ya.date -eq '2026-11-03') -and ($P.runnone.yours.kind -eq 'step')) ('{0}:{1}:{2}:{3}; runnone {4}' -f $ya.kind, $ya.step, $ya.why, $ya.date, $P.runnone.yours.kind)
} else { Check 'the generator ran on the tabs fixture' $false }

# -- the pages to read in two groups, the side bar's looks, a step to run again ---------------------------------------
$sp = Join-Path $base 'split'
Put (Join-Path $sp 'status.yaml') @('parts:', '  rew:  { stage: design, edits: open, path: rew }', '  ans:  { stage: design, edits: open, path: ans }',
    '  prom: { stage: design, edits: open, path: prom }', '  word: { stage: design, edits: open, path: word }', '  nev:  { stage: design, edits: open, path: nev }',
    '  rer:  { stage: design, edits: open, path: rer }')
$schecks = Join-Path $sp 'method/checks'
New-Item -ItemType Directory -Path $schecks -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'method/checks/check_reviews.ps1') -Destination $schecks
$clause = @('## 4. A theme', '', '- **C-4.1** the first promise', '- **C-4.2** the second promise', '', 'a line of wording')
foreach ($dn in @('CONTRACT', 'README', 'VALIDATION')) { Doc (Join-Path $sp "rew/$dn.md") '2026-11-10, to rework' @("the $dn of rew") }
foreach ($pn in @('ans', 'prom', 'word')) { foreach ($dn in @('README', 'VALIDATION')) { Doc (Join-Path $sp "$pn/$dn.md") '2026-11-10, ok' @("the $dn of $pn") }; Doc (Join-Path $sp "$pn/CONTRACT.md") '2026-11-10, ok' $clause }
foreach ($dn in @('CONTRACT', 'README', 'VALIDATION')) { Doc (Join-Path $sp "nev/$dn.md") 'not yet' @("the $dn of nev") }
foreach ($dn in @('CONTRACT', 'README')) { Doc (Join-Path $sp "rer/$dn.md") '2026-11-10, ok' @("the $dn of rer") }
$rerSteps = @('## 4. By hand', '', '- [ ] **H-1** the first step', '  - Do: a thing', '  - See: a line', '  - Proves: C-4.1: a reason', '- [ ] **H-2** the second step', '  - Do: a thing', '  - See: a line', '  - Proves: C-4.1: a reason', '',
    '## 5. Run log', '', '| Date | Who | Steps | Verdict | Notes |', '|---|---|---|---|---|', '| 2026-11-10 | the owner | H-1 to H-2 | green | |')
Doc (Join-Path $sp 'rer/VALIDATION.md') '2026-11-10, ok' $rerSteps
$null = & git.exe -C $sp init -q 2>$null
CommitAt $sp '2026-11-10T10:00:00+01:00'
# after his marks: a page reworked after his "to rework"; his note answered (and on another page answered and okayed);
# a clause changed; wording changed; a step changed after its run
Doc (Join-Path $sp 'rew/README.md') '2026-11-10, to rework' @('the README of rew, reworked')
Doc (Join-Path $sp 'ans/CONTRACT.md') '2026-11-10, ok' ($clause + @('// why this line?', '// agent: because of the second promise; I can cut it'))
Doc (Join-Path $sp 'ans/VALIDATION.md') '2026-11-10, ok' @('the VALIDATION of ans', '// a question', '// agent: an answer', '// ok')
Doc (Join-Path $sp 'prom/CONTRACT.md') '2026-11-10, ok' @('## 4. A theme', '', '- **C-4.1** the first promise, now wider', '- **C-4.2** the second promise', '', 'a line of wording')
Doc (Join-Path $sp 'word/CONTRACT.md') '2026-11-10, ok' @('## 4. A theme', '', '- **C-4.1** the first promise', '- **C-4.2** the second promise', '', 'a line of wording, reworded')
$rerNow = @($rerSteps); $rerNow[8] = '  - See: another line'
Doc (Join-Path $sp 'rer/VALIDATION.md') '2026-11-10, ok' $rerNow
CommitAt $sp '2026-11-12T10:00:00+01:00'
$v = ViewOf $sp
if ($v) {
    $P = @{}; foreach ($part in @($v.parts)) { $P[$part.name] = $part }
    $K = { param($pn) (@($P[$pn].waits | ForEach-Object { '{0}:{1}:{2}' -f $_.label, $_.kind, $_.first }) -join ',') }
    Check 'a page reworked after his "to rework" is read first' ((& $K 'rew') -eq 'README:reworked:True') (& $K 'rew')
    Check 'a note of his answered and not okayed is read first; one okayed waits for nothing' ((& $K 'ans') -eq 'CONTRACT:answer:True') (& $K 'ans')
    Check 'a contract whose clause changed is read first; wording alone is the rest' (((& $K 'prom') -eq 'CONTRACT:promise:True') -and ((& $K 'word') -eq 'CONTRACT:changed:False')) ("prom {0}; word {1}" -f (& $K 'prom'), (& $K 'word'))
    Check 'the one line''s two figures: the pages that answer him or change a promise, the rest' (($v.summary.pages_first -eq 3) -and ($v.summary.pages_rest -eq 5) -and ($v.summary.pages_waiting -eq 8)) ("first {0}, rest {1}, all {2}" -f $v.summary.pages_first, $v.summary.pages_rest, $v.summary.pages_waiting)
    $rv = ReportOf $sp
    Check 'an answer, a rework and a clause changed shown as the review report says them' ($rv -and ((SameAsReport $v $rv) -eq '')) $(if ($rv) { SameAsReport $v $rv } else { 'no report' })
    $waitsAll = @($v.parts | ForEach-Object { @($_.waits) })
    $judged = @($rv.files | Where-Object { $_.state -in 'changed since', 'never reviewed', 'answered' })
    Check 'the pages waiting are the ones the report says changed, never read or answered, each counted once' ($rv -and ($waitsAll.Count -eq $judged.Count) -and ((@($waitsAll | ForEach-Object { $_.doc } | Sort-Object) -join ',') -eq (@($judged | ForEach-Object { $_.file } | Sort-Object) -join ','))) ('{0} | {1}' -f (@($waitsAll | ForEach-Object { $_.doc }) -join ','), (@($judged | ForEach-Object { $_.file }) -join ','))
    $lk = @('rew', 'ans', 'nev') | ForEach-Object { '{0}={1}/{2}' -f $_, $P[$_].looks.contract, $P[$_].looks.readme }
    Check 'each page''s look in the side bar''s words: to rework, reworked, ok, never read' (($lk -join ',') -eq 'rew=rework/reworked,ans=ok/ok,nev=never/never') ($lk -join ',')
    Check 'a step changed after its green run: to run again, the run''s look and words' (($P.rer.validation.look -eq 'run-rerun') -and ($P.rer.validation.word -eq '1 to run again') -and (@($P.rer.validation.steps | Where-Object { $_.rerun }).Count -eq 1)) ("{0} '{1}'" -f $P.rer.validation.look, $P.rer.validation.word)
    $h1 = @($P.rer.validation.steps | Where-Object { $_.id -eq 'H-1' })[0]
    Check 'a step unchanged since its green run is not to run again; a page with no step keeps its review dot' (($h1.run -eq 'good') -and (-not $h1.rerun) -and ($P.ans.validation.look -eq '')) ("H-1 {0} rerun '{1}'; ans '{2}'" -f $h1.run, $h1.rerun, $P.ans.validation.look)
    $yr = $P.rer.yours
    Check 'next for you: a step whose words changed since its run, to walk again; an answer still comes before it' (($yr.kind -eq 'again') -and ($yr.step -eq 'H-2') -and ($yr.why -eq 'rerun') -and ($yr.date -eq '2026-11-10') -and ($P.ans.yours.kind -eq 'answer')) ('{0}:{1}:{2}:{3}; ans {4}' -f $yr.kind, $yr.step, $yr.why, $yr.date, $P.ans.yours.kind)
} else { Check 'the generator ran on the split fixture' $false }
Check 'no pick: key in the road file: no pick in the data, the page keeps its one line' ($tb -and (Test-Path -LiteralPath (Join-Path $tb 'target/project_view.json')) -and ($null -eq (Get-Content -LiteralPath (Join-Path $tb 'target/project_view.json') -Raw -Encoding UTF8 | ConvertFrom-Json).pick))

# -- the pick: the road file's pages in its order, their states, the cut at ten, an answer on top; the next thing on Parts
$pf = Join-Path $base 'pick'
Put (Join-Path $pf 'status.yaml') @('parts:', '  alpha: { stage: design, edits: open, path: alpha }', '  beta:  { stage: design, edits: open, path: beta }',
    '  gamma: { stage: design, edits: open, path: gamma }', '  delta: { stage: design, edits: open, path: delta }', '  sleep: { stage: parked, edits: open, path: sleep }')
$pchecks = Join-Path $pf 'method/checks'
New-Item -ItemType Directory -Path $pchecks -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'method/checks/check_reviews.ps1') -Destination $pchecks
$thread = @('// why this line?', '// agent: because of the promise; I can cut it')
Doc (Join-Path $pf 'alpha/CONTRACT.md') 'not yet' @('the CONTRACT of alpha')
Doc (Join-Path $pf 'alpha/README.md') '2026-11-20, ok' @('the README of alpha')
Doc (Join-Path $pf 'alpha/VALIDATION.md') '2026-11-20' @('the VALIDATION of alpha')
foreach ($dn in @('README', 'VALIDATION')) { Doc (Join-Path $pf "beta/$dn.md") '2026-11-20, ok' @("the $dn of beta") }
Doc (Join-Path $pf 'beta/CONTRACT.md') '2026-11-20, ok' (@('the CONTRACT of beta') + $thread)
foreach ($dn in @('CONTRACT', 'README')) { Doc (Join-Path $pf "gamma/$dn.md") '2026-11-20, ok' @("the $dn of gamma") }
Doc (Join-Path $pf 'gamma/VALIDATION.md') '2026-11-20, ok' (@('## 4. By hand', '', '- [ ] **H-1** the first step', '  - Do: a thing', '- [ ] **H-2** the walk of the second', '  - Do: a thing', '- [ ] **H-3** the third', '  - Do: a thing', '',
    '## 5. Run log', '', '| Date | Who | Steps | Verdict | Notes |', '|---|---|---|---|---|', '| 2026-11-18 | the owner | H-1 | green | |'))
foreach ($dn in @('CONTRACT', 'README', 'VALIDATION')) { Doc (Join-Path $pf "delta/$dn.md") '2026-11-20, ok' @("the $dn of delta") }
foreach ($dn in @('CONTRACT', 'README')) { Doc (Join-Path $pf "sleep/$dn.md") '2026-11-20, ok' @("the $dn of sleep") }
Doc (Join-Path $pf 'sleep/VALIDATION.md') '2026-11-20, ok' (@('the VALIDATION of sleep') + $thread)
foreach ($i in 1..8) { Doc (Join-Path $pf "extra/x$i.md") 'not yet' @("extra page $i") }
Put (Join-Path $pf 'me/notes.md') @('# my own')
$pickLines = @('# a road', 'pick:', '  - { file: alpha/CONTRACT.md, why: "never read, read it first" }', '  - { file: alpha/README.md, why: "ok, unchanged" }',
    '  - { file: missing/nothing.md, why: "no such page" }', '  - { file: alpha/VALIDATION.md, why: "read, unchanged" }', '  - { file: me/notes.md, why: "my own folder" }')
foreach ($i in 1..8) { $pickLines += ('  - {{ file: extra/x{0}.md, why: "extra {0}, with a comma, inside" }}' -f $i) }
Put (Join-Path $pf 'road.yaml') ($pickLines + @('steps:', '  - state: now', '    step: "the step"'))
$null = & git.exe -C $pf init -q 2>$null
CommitAt $pf '2026-11-19T10:00:00+01:00'
$pj = Join-Path $pf 'target/project_view.json'
$po = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $view -Json -NoTokens -Root $pf 2>$null | ForEach-Object { "$_" })
$v = $null; if (Test-Path -LiteralPath $pj) { $v = Get-Content -LiteralPath $pj -Raw -Encoding UTF8 | ConvertFrom-Json }
if ($v -and $v.pick) {
    $it = @($v.pick.items)
    $order = @($it | ForEach-Object { $_.file }) -join ','
    $want = 'beta/CONTRACT.md,alpha/CONTRACT.md,alpha/README.md,alpha/VALIDATION.md,' + ((1..7 | ForEach-Object { "extra/x$_.md" }) -join ',')
    Check 'the pick: carried in its order, ten at most, an answer the pick does not name on top' (($order -eq $want) -and ($v.pick.from -eq 'road.yaml')) $order
    $sts = @($it | ForEach-Object { '{0}={1}/{2}' -f $_.file, $_.look, $_.done }) | Select-Object -First 4
    Check 'the pick: each page with its look, a page marked read or ok and unchanged done' (($sts -join ',') -eq 'beta/CONTRACT.md=ok/False,alpha/CONTRACT.md=never/False,alpha/README.md=ok/True,alpha/VALIDATION.md=read/True') ($sts -join ',')
    Check 'the pick: its why as written, a comma inside quotes kept' ((@($it)[1].why -eq 'never read, read it first') -and (@($it)[4].why -eq 'extra 1, with a comma, inside')) ("'{0}' '{1}'" -f @($it)[1].why, @($it)[4].why)
    Check 'the pick: a done page not counted in what is left' (($v.pick.total -eq 11) -and ($v.pick.left -eq 9)) ("{0} of {1}" -f $v.pick.left, $v.pick.total)
    Check 'the pick: the answer on top marked so, a parked part''s answer not listed' ((@($it)[0].top -eq $true) -and (@($it | Where-Object { $_.top }).Count -eq 1) -and (@($it | Where-Object { $_.file -like 'sleep/*' }).Count -eq 0)) (@($it | Where-Object { $_.top } | ForEach-Object { $_.file }) -join ',')
    $lo = @($v.pick.left_out) -join ' | '
    Check 'the pick: a missing file, the agent''s own folder and the eleventh left out, named in one line of the output' ((@($v.pick.left_out).Count -eq 3) -and ($lo -match 'missing/nothing\.md \(no such file\)') -and ($lo -match 'me/notes\.md') -and ($lo -match 'extra/x8\.md \(beyond the tenth\)') -and (@($po | Where-Object { $_ -match '^pick: left out of road\.yaml: ' -and $_ -match 'missing/nothing\.md' -and $_ -match 'x8' }).Count -eq 1)) ($lo + ' || ' + ($po -join ' | '))
    $P = @{}; foreach ($part in @($v.parts)) { $P[$part.name] = $part }
    $Y = { param($pn) $y = $P[$pn].yours; '{0}:{1}{2}:{3}' -f $y.kind, $y.doc, $y.step, $y.why }
    Check 'next for you: a picked page of the part not done, the first in the pick''s order, with its why' ((& $Y 'alpha') -eq 'pick:alpha/CONTRACT.md:never read, read it first') (& $Y 'alpha')
    Check 'next for you: else an answer waiting in one of its pages' ((& $Y 'beta') -eq 'answer:beta/CONTRACT.md:answers your note') (& $Y 'beta')
    Check 'next for you: else its first step by hand never run, by id and title' (((& $Y 'gamma') -eq 'step:H-2:') -and ($P.gamma.yours.title -eq 'the walk of the second')) ("{0} '{1}'" -f (& $Y 'gamma'), $P.gamma.yours.title)
    Check 'next for you: else nothing; a parked part nothing either' (((& $Y 'delta') -eq 'none::') -and ((& $Y 'sleep') -eq 'none::')) ("{0}; {1}" -f (& $Y 'delta'), (& $Y 'sleep'))
} else { Check 'the generator ran on the pick fixture and wrote a pick' $false ($po -join ' | ') }

# -- the canvas: the families, the chart's first week and its means, the target --------------------------
# Families: three parts under one folder; three at the root whose names start alike; two rows naming one family by its
# word; a folder of three, one of which says family: none (the two left are no family). No target in its road file.
$fm = Join-Path $base 'fam'
Put (Join-Path $fm 'status.yaml') @('parts:',
    '  ca: { stage: design, edits: open, path: crates/a }', '  cb: { stage: design, edits: open, path: crates/b }', '  cc: { stage: design, edits: open, path: crates/c }',
    '  axs_one: { stage: design, edits: open, path: axs_one }', '  axs_two: { stage: design, edits: open, path: axs_two }', '  axs-three: { stage: design, edits: open, path: axs-three }',
    '  tool_x: { stage: design, edits: open, path: tools/x, family: kit }', '  tool_y: { stage: design, edits: open, path: other/y, family: kit }',
    '  l1: { stage: design, edits: open, path: libs/l1 }', '  l2: { stage: design, edits: open, path: libs/l2 }', '  l3: { stage: design, edits: open, path: libs/l3, family: none }',
    '  solo_a: { stage: design, edits: open, path: solo_a }')
foreach ($p in @('crates/a', 'crates/b', 'crates/c', 'axs_one', 'axs_two', 'axs-three', 'tools/x', 'other/y', 'libs/l1', 'libs/l2', 'libs/l3', 'solo_a')) { Put (Join-Path $fm "$p/README.md") @("# $p") }
Put (Join-Path $fm 'road.yaml') @('# a road with no target', 'steps:', '  - state: now', '    step: "the step"')
$null = & git.exe -C $fm init -q 2>$null
CommitAt $fm '2026-11-19T10:00:00+01:00'
$v = ViewOf $fm
if ($v) {
    $F = @{}; foreach ($part in @($v.parts)) { $F[$part.name] = $part }
    $fk = { param($pn) if ($F[$pn].family) { '{0}|{1}' -f $F[$pn].family.key, $F[$pn].family.name } else { 'none' } }
    Check 'a family by folder: three parts under one folder, named after it' (((& $fk 'ca') -eq 'folder:crates|the three crates') -and ((& $fk 'cc') -eq 'folder:crates|the three crates') -and ($F.ca.family.why -eq 'three parts under crates/')) ("{0}; {1}" -f (& $fk 'ca'), $F.ca.family.why)
    Check 'a family by the names'' start: three at the root up to a _ or a -, named after the start' (((& $fk 'axs_one') -eq 'start:|axs|the three axs') -and ((& $fk 'axs-three') -eq 'start:|axs|the three axs') -and ((& $fk 'solo_a') -eq 'none')) ("{0}; {1}; solo {2}" -f (& $fk 'axs_one'), (& $fk 'axs-three'), (& $fk 'solo_a'))
    Check 'family: naming one: the rows saying it are that family, wherever their folders' (((& $fk 'tool_x') -eq 'word:kit|kit') -and ((& $fk 'tool_y') -eq 'word:kit|kit') -and ($F.tool_x.family.why -eq 'its row says family: kit')) ("{0}; {1}" -f (& $fk 'tool_x'), (& $fk 'tool_y'))
    Check 'family: none: the row stays out of any, and the two left under its folder are no family' (((& $fk 'l3') -eq 'none') -and ((& $fk 'l1') -eq 'none') -and ((& $fk 'l2') -eq 'none')) ("{0}; {1}; {2}" -f (& $fk 'l1'), (& $fk 'l2'), (& $fk 'l3'))
    $fl2 = @($v.families | ForEach-Object { '{0}={1}' -f $_.name, (@($_.members) -join '+') }) -join ', '
    Check 'the families in the data, in the table''s order, each with its members' ($fl2 -eq 'the three crates=ca+cb+cc, the three axs=axs_one+axs_two+axs-three, kit=tool_x+tool_y') $fl2
    Check 'no target: in the road file: no target in the data, the chart ends today' ($null -eq $v.target) ($v.target | ConvertTo-Json -Compress)
} else { Check 'the generator ran on the families fixture' $false }

# The chart's first week: a first commit a year before the first real lines (a data file alone, which counts no line);
# the means since that week; a target further than a fifth of the chart.
$wk = Join-Path $base 'weeks'
Put (Join-Path $wk 'data/first.csv') @('1,2', '3,4')
$null = & git.exe -C $wk init -q 2>$null
CommitAt $wk '2025-11-12T10:00:00+01:00'
Put (Join-Path $wk 'README.md') @('# weeks', 'a line')
Put (Join-Path $wk 'x.ps1') @('1', '2', '3')
CommitAt $wk '2026-11-10T10:00:00+01:00'
$tdate = (Get-Date).Date.AddDays(70).ToString('yyyy-MM-dd')
Put (Join-Path $wk 'road.yaml') @('# a road', ('target: {{ date: {0}, lines: 900, note: "a note, with a comma" }}' -f $tdate))
$v = ViewOf $wk
if ($v) {
    $g0 = @($v.growth)[0]
    Check 'the chart begins at the first week that holds real lines, a year after the first commit' (($g0.week -eq '2026-11-09') -and ($g0.total -eq 5) -and ($v.code_pace.since -eq '2026-11-09')) ("first week {0} total {1}; since {2}; {3} weeks" -f $g0.week, $g0.total, $v.code_pace.since, @($v.growth).Count)
    $days = ((Get-Date).Date - [datetime] '2026-11-09').Days + 1
    $wantW = [math]::Round(5 * 7 / $days); $wantM = [math]::Round(5 * 30.4375 / $days)
    Check 'the means per week and per month since that week' (($v.code_pace.per_week -eq $wantW) -and ($v.code_pace.per_month -eq $wantM) -and ($v.code_pace.days -eq $days)) ("{0} a week, {1} a month over {2} days; want {3}, {4}" -f $v.code_pace.per_week, $v.code_pace.per_month, $v.code_pace.days, $wantW, $wantM)
    $tg = $v.target
    Check 'the target as the road file writes it: its date, its lines, its note' ($tg -and ($tg.date -eq $tdate) -and ($tg.lines -eq 900) -and ($tg.note -eq 'a note, with a comma') -and ($tg.from -eq 'road.yaml')) ($tg | ConvertTo-Json -Compress)
    Check 'a target further than a fifth of the chart: its weeks past a quarter of the weeks shown, the axis to be cut' ($tg -and ($tg.weeks -ge 9.9) -and ($tg.weeks -gt ((@($v.growth).Count - 1) / 4))) $(if ($tg) { 'weeks {0}, chart {1} weeks' -f $tg.weeks, @($v.growth).Count } else { 'no target' })
} else { Check 'the generator ran on the weeks fixture' $false }

# The weeks add up to the tree: files moved, in one commit each, into a hidden path, under a row not ours, into a
# worktree's folder and to a data file's name (paths the counts refuse); the last week's total and each kind equal the
# tree's. A move read as a rename would keep its lines at the old place.
$mv = Join-Path $base 'moves'
Put (Join-Path $mv 'status.yaml') @('parts:', '  app:    { stage: design, edits: open, path: app }', '  vendor: { edits: ask, path: vendor }')
Put (Join-Path $mv 'road.yaml') @('page_hide_paths: ["me/"]')
foreach ($mvName in @('hide', 'ours', 'wt', 'data', 'stay')) { Put (Join-Path $mv "notes/$mvName.md") @(1..10 | ForEach-Object { "line $_ of $mvName" }) }
Put (Join-Path $mv 'app/a.ps1') @('1', '2', '3')
$null = & git.exe -C $mv init -q 2>$null
CommitAt $mv '2026-11-02T10:00:00+01:00'
function MoveAt([string] $from, [string] $to, [string] $when) { $null = New-Item -ItemType Directory -Path (Split-Path -Parent (Join-Path $mv $to)) -Force; $null = & git.exe -C $mv mv $from $to 2>$null; CommitAt $mv $when }
MoveAt 'notes/hide.md' 'me/hide.md' '2026-11-03T10:00:00+01:00'
MoveAt 'notes/ours.md' 'vendor/ours.md' '2026-11-04T10:00:00+01:00'
MoveAt 'notes/wt.md' '.claude/worktrees/x/wt.md' '2026-11-05T10:00:00+01:00'
MoveAt 'notes/data.md' 'notes/data.csv' '2026-11-10T10:00:00+01:00'
$v = ViewOf $mv
if ($v) {
    $last = @($v.growth)[-1]
    $kinds = @($v.areas | ForEach-Object { '{0}={1}/{2}' -f $_, $last.$_, $v.tree.$_ }) -join ','
    Check 'a file moved into a hidden path, under a row not ours, into a worktree and to a data file: the last week''s total is the tree''s' (($last.total -eq $v.tree.total) -and ($v.tree.total -eq 17)) ("week {0}, tree {1}" -f $last.total, $v.tree.total)
    Check 'and each kind of the last week is the tree''s' (@($v.areas | Where-Object { $last.$_ -ne $v.tree.$_ }).Count -eq 0) $kinds
    Check 'the moved files'' lines named apart where they landed: hidden, not ours' (((@($v.hidden.paths | ForEach-Object { '{0}={1}' -f $_[0], $_[1] }) -join ',') -eq 'me=10') -and ($v.not_ours.lines -eq 10)) ("hidden {0}; not ours {1}" -f (@($v.hidden.paths | ForEach-Object { '{0}={1}' -f $_[0], $_[1] }) -join ','), $v.not_ours.lines)
} else { Check 'the generator ran on the moves fixture' $false }

# -- the tokens' three figures, the models' order, the sessions: made-up logs under -Out -----------------------------
$tk = Join-Path $base 'tokE'
Put (Join-Path $tk 'README.md') @('# tokens')
$null = & git.exe -C $tk init -q 2>$null
CommitAt $tk '2026-11-10T08:00:00+01:00'
Put (Join-Path $tk 'road.yaml') @('# a road', 'sessions:', '  - { at: "2026-11-10 09", name: "the morning''s subject, as written" }', '  - { at: "2026-11-12 22", name: "a late subject, an hour after" }')
$tkOut = Join-Path $base 'tokE-out'
$d0 = (Get-Date).ToString('yyyy-MM-dd'); $d3 = (Get-Date).Date.AddDays(-3).ToString('yyyy-MM-dd'); $d10 = (Get-Date).Date.AddDays(-10).ToString('yyyy-MM-dd')
function URow([string] $day, [string] $model, [int] $in, [int] $cw, [int] $cr, [int] $out, [double] $usd, [bool] $pass) { return ('{{"day":"{0}","project":"x","model":"{1}","messages":1,"input":{2},"cache_write":{3},"cache_read":{4},"output":{5},"cost_usd":{6},"here":true,"pass":{7}}}' -f $day, $model, $in, $cw, $cr, $out, $usd.ToString([Globalization.CultureInfo]::InvariantCulture), $pass.ToString().ToLowerInvariant()) }
$urows = @((URow $d0 'haiku-5-5' 1000 2000 3000 4000 1.5 $false), (URow $d0 'opus-4-8' 10 20 30 40 0.5 $true), (URow $d3 'opus-5-5' 100 200 300 400 2.25 $false), (URow $d10 'fable-5-2' 1 2 3 4 10 $false), (URow $d10 'mystery-9' 1 1 1 1 0 $false),
    '{"day":"2026-01-01","project":"y","model":"sonnet-5","messages":1,"input":9,"cache_write":9,"cache_read":9,"output":9,"cost_usd":99,"here":false,"pass":false}')
# the minutes: a first session cut at 11:31 (a pause of 61 minutes) and not at 10:30 (60 minutes); a second the same
# morning; an evening the next day with no pass; a third day whose passes' names are long, and a subject an hour after it
$um = @('["2026-11-10 09:00",false,2,1,1,1,1,1.0]', '["2026-11-10 09:30",true,1,1,1,1,1,2.0]', '["2026-11-10 10:30",false,1,1,1,1,1,0.5]',
    '["2026-11-10 11:31",false,1,1,1,1,1,0.25]', '["2026-11-10 11:40",true,3,1,1,1,1,0.75]', '["2026-11-11 20:00",false,1,1,1,1,1,1.0]',
    '["2026-11-12 21:00",false,1,1,1,1,1,0.1]', '["2026-11-12 21:50",true,1,1,1,1,1,0.2]')
Put (Join-Path $tkOut 'usage.json') @(('{{"generated":"2026-11-20 10:00","transcripts":true,"since":"2026-01-01","days":4,"sessions":3,"rates_read":"2026-11-20","rates":{{}},"unpriced":[],"rows":[{0}],"minutes":[{1}],"totals":{{"messages":6,"all":1,"output":1,"cache_read":1,"cost_usd":113.25}},"totals_here":{{"messages":5}}}}' -f ($urows -join ','), ($um -join ',')))
function PRow([string] $ended, [string] $name, [double] $usd) { return ('{{"ended":"{0}","project":"x","pass":"{1}","model":"opus","minutes":5,"tokens":100,"tool_calls":1,"here":true,"in":10,"cache_write":0,"cache_read":0,"out":5,"usd":{2}}}' -f $ended, $name, $usd.ToString([Globalization.CultureInfo]::InvariantCulture)) }
$long1 = 'a first pass whose name runs on for a long while'; $long2 = 'a second pass whose name runs on as long'
$prs = @((PRow '2026-11-10 09:45' 'pass one' 2.0), (PRow '2026-11-10 11:45' 'pass two' 0.5), (PRow '2026-11-10 11:46' 'pass three' 0.25), (PRow '2026-11-12 21:55' $long1 0.1), (PRow '2026-11-12 21:56' $long2 0.1))
Put (Join-Path $tkOut 'passes.json') @(('{{"generated":"2026-11-20 10:00","transcripts":true,"rates_read":"2026-11-20","unpriced":[],"skipped":0,"rows":[{0}],"totals":{{"passes":5,"minutes":25,"tokens":500}}}}' -f ($prs -join ',')))
$null = & powershell -NoProfile -ExecutionPolicy Bypass -File $view -Json -NoTokens -Root $tk -Out $tkOut 2>$null
$ve = $null; $ej = Join-Path $tkOut 'project_view.json'; if (Test-Path -LiteralPath $ej) { $ve = Get-Content -LiteralPath $ej -Raw -Encoding UTF8 | ConvertFrom-Json }
if ($ve -and $ve.tokens.figures) {
    $fg = $ve.tokens.figures
    $say = { param($f) '{0}$ in {1} out {2} cr {3}' -f ([string] $f.usd), ([string] $f.in), ([string] $f.out), ([string] $f.cache_read) }
    Check 'the three figures: today, in dollars, its input, output and cache read apart' (((& $say $fg.today)) -eq '2$ in 3030 out 4040 cr 3030') (& $say $fg.today)
    Check 'the three figures: the last seven days, today and the six before' (((& $say $fg.week)) -eq '4.25$ in 3330 out 4440 cr 3330') (& $say $fg.week)
    Check 'the three figures: since the first day, this project''s only, its day said' (((& $say $fg.all) -eq '14.25$ in 3335 out 4445 cr 3334') -and ($fg.since -eq $d10)) ("{0}; since {1}" -f (& $say $fg.all), $fg.since)
    Check 'the layers by model in their fixed order: the family first, the newer first, another by name' ((@($ve.tokens.models) -join ',') -eq 'fable-5-2,opus-5-5,opus-4-8,haiku-5-5,mystery-9') (@($ve.tokens.models) -join ',')
    $ss = @($ve.tokens.sessions)
    $st = @($ss | ForEach-Object { '{0}..{1}' -f $_.start, $_.end.Substring(11) }) -join ', '
    Check 'the sessions newest first, cut at a pause over an hour and not at an hour' ($st -eq '2026-11-12 21:00..21:50, 2026-11-11 20:00..20:00, 2026-11-10 11:31..11:40, 2026-11-10 09:00..10:30') $st
    $sum = @($ss | ForEach-Object { '{0}+{1}={2}' -f ([string] $_.pass_usd), ([string] $_.thread_usd), ([string] $_.usd) }) -join ', '
    Check 'a session''s three sums: its passes'', its thread''s and the two together, equal to its messages''' ($sum -eq '0.2+0.1=0.3, 0+1=1, 0.75+0.25=1, 2+1.5=3.5') $sum
    Check 'a session''s messages counted, its passes the ones that ended in it' (((@($ss | ForEach-Object { $_.messages }) -join ',') -eq '2,1,4,4') -and ((@($ss | ForEach-Object { $_.passes }) -join ',') -eq '2,0,2,1')) ("{0} | {1}" -f (@($ss | ForEach-Object { $_.messages }) -join ','), (@($ss | ForEach-Object { $_.passes }) -join ','))
    Check 'a session''s subject from the road file: its at hour inside, or within an hour of it' (($ss[3].subject -eq 'the morning''s subject, as written') -and ($ss[3].from -eq 'road') -and ($ss[0].subject -eq 'a late subject, an hour after') -and ($ss[0].from -eq 'road')) ("'{0}' {1}; '{2}' {3}" -f $ss[3].subject, $ss[3].from, $ss[0].subject, $ss[0].from)
    Check 'a session without a subject written: its passes'' names joined; none, no subject' (($ss[2].subject -eq 'pass two, pass three') -and ($ss[2].from -eq 'passes') -and ($ss[1].subject -eq '') -and ($ss[1].from -eq '')) ("'{0}' {1}; '{2}'" -f $ss[2].subject, $ss[2].from, $ss[1].subject)
    Check 'a session''s when: its day and the part of the day, or its hour when another that day began in the same part' ((@($ss | ForEach-Object { '{0} {1}' -f $_.day, $_.part }) -join ', ') -eq '2026-11-12 evening, 2026-11-11 evening, 2026-11-10 11:31, 2026-11-10 09:00') (@($ss | ForEach-Object { '{0} {1}' -f $_.day, $_.part }) -join ', ')
    Check 'a session unfolds into its passes, each as the passes'' list draws it' (((@($ss[2].items | ForEach-Object { $_[1] }) -join ',') -eq 'pass two,pass three') -and (@($ss[2].items)[0][7] -eq 0.5)) (@($ss[2].items | ForEach-Object { $_[1] }) -join ',')
} else { Check 'the generator ran on the made-up token logs and wrote the figures' $false }
# the passes' names cut near eighty characters, when no subject is written: the same logs, the road file without sessions
Put (Join-Path $tk 'road.yaml') @('# a road with no sessions')
$null = & powershell -NoProfile -ExecutionPolicy Bypass -File $view -Json -NoTokens -Root $tk -Out $tkOut 2>$null
$ve = $null; if (Test-Path -LiteralPath $ej) { $ve = Get-Content -LiteralPath $ej -Raw -Encoding UTF8 | ConvertFrom-Json }
$s0 = $(if ($ve) { @($ve.tokens.sessions)[0] } else { $null })
Check 'a subject of passes'' names cut at about eighty characters' ($s0 -and ($s0.from -eq 'passes') -and ($s0.subject.Length -le 81) -and ($s0.subject.EndsWith([string] [char] 0x2026)) -and ($s0.subject.StartsWith($long1 + ', '))) $(if ($s0) { "'{0}' ({1})" -f $s0.subject, $s0.subject.Length } else { 'no session' })
# usage.ps1 writes each message's minute beside its rows, this project's only: the made-up transcripts of tokA
Check 'usage.json: this project''s messages by their minute, thread and pass apart, the rows unchanged' ($ua -and @($ua.minutes).Count -eq 3 -and ((@($ua.minutes | ForEach-Object { '{0}/{1}/{2}' -f $_[0], $_[1], $_[2] }) -join ',') -match '^\d{4}-\d{2}-\d{2} \d{2}:01/False/1,\d{4}-\d{2}-\d{2} \d{2}:02/False/1,\d{4}-\d{2}-\d{2} \d{2}:04/True/1$')) $(if ($ua) { @($ua.minutes | ForEach-Object { '{0}/{1}/{2}' -f $_[0], $_[1], $_[2] }) -join ',' } else { 'no usage.json' })

# -- the walk's own repository (C-4.8): made under target/ only, the same at each run, every state a step shows -----
$ws = Join-Path $PSScriptRoot 'walk_sample.ps1'
$w1 = Join-Path $base 'walk1'; $w2 = Join-Path $base 'walk2'
$wo1 = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $ws -Into $w1 2>$null | ForEach-Object { "$_" }); $wc1 = $LASTEXITCODE
$wo2 = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $ws -Into $w2 2>$null | ForEach-Object { "$_" }); $wc2 = $LASTEXITCODE
$wj1 = Join-Path $w1 'target/project_view.json'; $wj2 = Join-Path $w2 'target/project_view.json'
Check 'the walk''s sample: made under target/, a git repository of its own, its page''s path printed last' (($wc1 -eq 0) -and (Test-Path -LiteralPath (Join-Path $w1 '.git')) -and (Test-Path -LiteralPath $wj1) -and ($wo1.Count -and $wo1[-1] -eq (Join-Path $w1 'target\project_page.html'))) ("exit $wc1; " + ($wo1 -join ' | '))
$outside = Join-Path $root 'walk-refused'
$ro = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $ws -Into $outside 2>$null | ForEach-Object { "$_" }); $rc = $LASTEXITCODE
$held = Join-Path $base 'walk-held'
Put (Join-Path $held 'keep.txt') @('not a sample')
$ho = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $ws -Into $held 2>$null | ForEach-Object { "$_" }); $hc = $LASTEXITCODE
Check 'the walk''s sample: a place outside target/ refused, nothing made; a folder holding something else refused, left as it was' (($rc -eq 1) -and -not (Test-Path -LiteralPath $outside) -and ($ro[-1] -match '^walk_sample: refused, ') -and ($hc -eq 1) -and (Test-Path -LiteralPath (Join-Path $held 'keep.txt')) -and -not (Test-Path -LiteralPath (Join-Path $held '.git'))) ("exit $rc, $hc; " + (($ro + $ho) -join ' | '))
$bare = { param($p) if (-not (Test-Path -LiteralPath $p)) { return '' }; [regex]::Replace([IO.File]::ReadAllText($p, $utf8), '\d{4}-\d{2}-\d{2}(?:[ T]\d{2}:\d{2}(?::\d{2})?)?', 'D') }
$b1 = & $bare $wj1; $b2 = & $bare $wj2
Check 'the walk''s sample made twice: the same page data once its dates and its making time are taken out' (($wc2 -eq 0) -and $b1 -and ($b1 -ceq $b2)) ("exit $wc2; {0} vs {1} characters" -f $b1.Length, $b2.Length)
$sv = $null; if (Test-Path -LiteralPath $wj1) { $sv = Get-Content -LiteralPath $wj1 -Raw -Encoding UTF8 | ConvertFrom-Json }
if ($sv) {
    $S = @{}; foreach ($part in @($sv.parts)) { $S[$part.name] = $part }
    $L = { param($pn) '{0}/{1}/{2}/{3}' -f $S[$pn].looks.contract, $S[$pn].looks.readme, $S[$pn].looks.validation, $S[$pn].validation.look }
    Check 'the sample: alpha in test, its three pages ok, every step run, nothing next for you' (((& $L 'alpha') -eq 'ok/ok/ok/run-green') -and ($S.alpha.steps.desk -eq 1) -and ($S.alpha.yours.kind -eq 'none')) ("{0} desk {1} yours {2}" -f (& $L 'alpha'), $S.alpha.steps.desk, $S.alpha.yours.kind)
    $bw = @($S.beta.waits | ForEach-Object { '{0}:{1}' -f $_.label, $_.kind }) -join ','
    Check 'the sample: beta''s contract changed since the hour of the mark, a promise; its README answered; its validation never read' (((& $L 'beta') -eq 'changed/ok/never/run-failed') -and ($bw -eq 'CONTRACT:promise,README:answer,VALIDATION:never') -and (@($S.beta.waits)[0].why -match '^changed since your ok of \d{4}-\d{2}-\d{2} 15:00$')) ("{0}; {1}; {2}" -f (& $L 'beta'), $bw, @($S.beta.waits)[0].why)
    $bs = @($S.beta.validation.steps | ForEach-Object { '{0}={1}{2}' -f $_.id, $_.run, $(if ($_.rerun) { '+again' } else { '' }) }) -join ','
    Check 'the sample: beta''s steps, one to run again, one never run, one failed; its next a picked page' (($bs -eq 'H-1=good+again,H-2=,H-3=failed') -and ($S.beta.yours.kind -eq 'pick') -and ($S.beta.yours.doc -eq 'beta/CONTRACT.md')) ("{0}; {1} {2}" -f $bs, $S.beta.yours.kind, $S.beta.yours.doc)
    Check 'the sample: gamma never read, one step and no run; its next the picked README' (((& $L 'gamma') -eq 'never/never/never/run-none') -and ($S.gamma.validation.word -eq 'nothing run') -and ($S.gamma.yours.doc -eq 'gamma/README.md')) ("{0} '{1}' {2}" -f (& $L 'gamma'), $S.gamma.validation.word, $S.gamma.yours.doc)
    $sf = @($sv.families | ForEach-Object { '{0}={1}' -f $_.name, (@($_.members) -join '+') }) -join ','
    Check 'the sample: a family of three under tools/, one member''s contract changed since its ok' (($sf -eq 'the three tools=tool_one+tool_two+tool_three') -and ($S.tool_two.looks.contract -eq 'changed') -and ($S.tool_one.looks.contract -eq 'ok')) ("{0}; {1}" -f $sf, $S.tool_two.looks.contract)
    Check 'the sample: a parked part and a row not ours, quiet' (($S.old.quiet -eq 'parked') -and ($S.vendor.quiet -eq 'not ours') -and ($sv.not_ours.lines -eq 150)) ("'{0}' '{1}' {2}" -f $S.old.quiet, $S.vendor.quiet, $sv.not_ours.lines)
    $pk = @($sv.pick.items | ForEach-Object { '{0}:{1}{2}' -f $_.file, $(if ($_.done) { 'done' } else { 'left' }), $(if ($_.top) { ':top' } else { '' }) }) -join ','
    Check 'the sample: two moves, the pick in its order with a page done and an answer on top' (((@($sv.now | ForEach-Object { $_.verb }) -join ',') -eq 'Walk,Decide') -and ($pk -eq 'beta/README.md:left:top,beta/CONTRACT.md:left,gamma/README.md:left,alpha/README.md:done')) $pk
    $rs = @($sv.road | ForEach-Object { $_.state }) -join ','
    Check 'the sample: the road, two done, one now with yours, two next, two later; the target three weeks ahead at the lines plus 500' (($rs -eq 'done,done,now,next,next,later,later') -and (@($sv.road)[2].yours) -and ($sv.target.date -eq (Get-Date).Date.AddDays(21).ToString('yyyy-MM-dd')) -and ($sv.target.lines -eq $sv.tree.total + 500)) ("{0}; {1} {2} for {3}" -f $rs, $sv.target.date, $sv.target.lines, $sv.tree.total)
    $g = @($sv.growth)
    $monday = (Get-Date).Date.AddDays(-(([int] (Get-Date).DayOfWeek + 6) % 7))
    Check 'the sample: six weeks of code from the first with real lines, the front the second week, the last week the tree' (($g.Count -eq 6) -and ($g[0].week -eq $monday.AddDays(-35).ToString('yyyy-MM-dd')) -and ($g[0].front -eq 0) -and ($g[1].front -gt 0) -and ($g[-1].total -eq $sv.tree.total) -and (@('front', 'docs', 'yaml', 'scripts', 'other') | Where-Object { -not ($sv.tree.$_ -gt 0) }).Count -eq 0) ("{0} weeks from {1}, last {2}, tree {3}" -f $g.Count, $g[0].week, $g[-1].total, $sv.tree.total)
    Check 'the sample: a file moved into notes/ hidden, its lines named apart' ((((@($sv.hidden.paths | ForEach-Object { '{0}={1}' -f $_[0], $_[1] }) -join ',') -eq 'notes=40')) -and ($g[4].delta -lt 0)) (@($sv.hidden.paths | ForEach-Object { '{0}={1}' -f $_[0], $_[1] }) -join ',')
    $fg = $sv.tokens.figures
    Check 'the sample: the tokens, $3 today, $12 the last seven days, $20 since the first day, two models' (($fg.today.usd -eq 3) -and ($fg.week.usd -eq 12) -and ($fg.all.usd -eq 20) -and ((@($sv.tokens.models) -join ',') -eq 'fable-5-2,opus-5-5')) ("{0} {1} {2}; {3}" -f $fg.today.usd, $fg.week.usd, $fg.all.usd, (@($sv.tokens.models) -join ','))
    $ss = @($sv.tokens.sessions)
    Check 'the sample: six sessions, the oldest named by the road file, the newest by its passes, the others the thread alone' (($ss.Count -eq 6) -and ($ss[-1].from -eq 'road') -and ($ss[0].from -eq 'passes') -and (@($ss[1..4] | Where-Object { $_.subject }).Count -eq 0)) (@($ss | ForEach-Object { '{0}:{1}' -f $_.from, $_.subject }) -join ' | ')
} else { Check 'the generator made the walk''s sample''s data' $false ($wo1 -join ' | ') }

# -- the template: the three tabs, the hash, every section kept, the range and the kinds' buttons ------------------
$tpl = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'project_page.html'), $utf8)
$tabs = @('dashboard', 'parts', 'growth') | Where-Object { $tpl -notmatch ('role="tab" id="tab-{0}" data-tab="{0}" aria-controls="panel-{0}"' -f $_) -or $tpl -notmatch ('id="panel-{0}" role="tabpanel"' -f $_) }
Check 'the three tabs: a tab list, each tab a button with its panel; no Road tab nor panel' (($tpl -match 'role="tablist"') -and @($tabs).Count -eq 0 -and ($tpl -notmatch 'id="tab-road"') -and ($tpl -notmatch 'id="panel-road"')) ($tabs -join ',')
$ids = @('title', 'gate', 'meta', 'pick', 'grid', 'grid-key', 'road', 'done', 'plist', 'pone', 'code-now', 'code-week', 'code-mean', 'code-since', 'kinds', 'from', 'area', 'pace', 'tok-h', 'tok-figs', 'tok-legend', 'tok-view', 'tok-unit', 'tok-range', 'tok-chart', 'made-bar', 'made-legend', 'sessions', 'foot-1', 'theme')
$lost = @($ids | Where-Object { $tpl -notmatch ('id="{0}"' -f [regex]::Escape($_)) })
Check 'every block of the three screens is in the file' ($lost.Count -eq 0) ($lost -join ',')
Check 'In flight, Last merged, your move''s own box and the pages'' line are off the page' (@(@('moves', 'flight', 'merged', 'toread', 'delta', 'passes', 'f-made', 'f-passes') | Where-Object { $tpl -match ('id="{0}"' -f $_) }).Count -eq 0)
Check 'the hash selects the tab, none is the Dashboard; only the Dashboard shown at the start' (($tpl -match 'const TABS = \["dashboard", "parts", "growth"\]') -and ($tpl -match 'TABS\.includes\(n\) \? n : "dashboard"') -and ($tpl -match 'showTab\(location\.hash') -and ($tpl -match 'id="panel-dashboard" role="tabpanel"[^>]*tabindex="0">') -and (@([regex]::Matches($tpl, 'role="tabpanel"[^>]*hidden>')).Count -eq 2))
Check 'an old address, #road, #next or #now, opens the Dashboard' ($tpl -match 'const OLD_TAB = \{ now: "dashboard", next: "dashboard", road: "dashboard" \};')
Check 'the Dashboard from the top: the parts'' table, then the pick and the road side by side' ($tpl -match '(?s)id="panel-dashboard".*?id="grid".*?<div class="pv-row2">\s*<section class="pv-box pv-pick" id="pick".*?id="road-h">The road</h2><ol class="pv-list" id="road">')
Check 'the part chosen on Parts is kept in the address' (($tpl -match 'setHash\(`parts/\$\{name\}`\)') -and ($tpl -match '\^#\?parts\\/\(\.\+\)\$'))
Check 'the charts are drawn only in their shown tab' ($tpl -match 'tabShown !== "growth"\) return')
Check 'the code''s range: 1 month, 3 months, 6 months, since the start' ($tpl -match '\["1m", "1 month", 1\], \["3m", "3 months", 3\], \["6m", "6 months", 6\], \["all", "Since the start", 0\]')
Check 'the tokens'' range: 10 and 30 days by day, 6 months and All by week, in that order; two units' (($tpl -match '\["10", "10 days", 10, false\], \["30", "30 days", 30, false\], \["6m", "6 months", 182, true\], \["all", "All, by week", 0, true\]') -and ($tpl -match '\[\["usd", "dollars"\], \["tokens", "tokens"\]\]'))
Check 'the tokens'' two layers named from the data, one layer when the data cannot tell them apart' (($tpl -match '`\$\{who\}''s thread`') -and ($tpl -match '`the passes \$\{who\} launched`') -and ($tpl -match 'r\[7\] === true \|\| r\[7\] === false'))
Check 'each kind of the legend a button pressed while shown, the kinds off named in a grey line, kept per project' (($tpl -match 'el\("button", "pv-kind"\)') -and ($tpl -match 'aria-pressed", String\(on\)') -and ($tpl -match '`off: \$\{off\.join') -and ($tpl -match 'store\("pv-off"'))
Check 'a family folds into one row from the generator''s families, which unfolds; the folder rule kept for an older data block' (($tpl -match 'if \(Array\.isArray\(D\.families\)\)') -and ($tpl -match 'p\.family && p\.family\.key') -and ($tpl -match 'fold\[f\]\.length >= 3') -and ($tpl -match 'famOpen\.has\(f\.folder\)'))
Check 'resting on a family''s row says why it folded and names the word that changes it' ($tpl -match 'A row''s family: in status\.yaml changes it: another name, or none to stay out\.')
Check 'the road on the Dashboard: the step under way with its since, two next, two later, one line each; done on one line that unfolds nothing' (($tpl -match 'const ROAD_GROUPS = \[\["now", "Now", 1\], \["next", "Next", 2\], \["later", "Later", 2\]\];') -and ($tpl -match 'state === "now" \? `since \$\{dmy\(ds\[0\]\)\}`') -and ($tpl -match 'done\.textContent = `Done . \$\{plural\(ds\.length, "step"\)\}') -and ($tpl -notmatch 'doneOpen') -and ($tpl -notmatch 'roadMore'))
Check 'the tree''s bar in view under the code chart; no fold, no net lines chart, no pace line' (($tpl -match '(?s)id="area"></div>\s*<p class="pv-hint" id="pace"></p>\s*<div class="pv-made"><div class="pv-made-bar" id="made-bar">') -and ($tpl -notmatch 'What the tree is made of, folder by folder') -and ($tpl -notmatch 'Net lines each week') -and ($tpl -notmatch 'at this pace') -and ($tpl -notmatch 'id="activity"'))
Check 'the pick''s list: the moves first, a move whose verb is Read left out, then the pages with Read in their box; its count the moves and the pages left' (($tpl -match 'String\(n\.verb \|\| ""\)\.trim\(\)\.toLowerCase\(\) !== "read"') -and ($tpl -match 'li\.appendChild\(verbBox\("Read"\)\);') -and ($tpl -match 'const count = moves\.length \+ left\.length;') -and ($tpl -match '`\$\{D\.agent \|\| "the agent"\}''s pick . \$\{count\} left`') -and ($tpl -match 'for \(const it of left\.concat\(done\)\)'))
Check 'the pick: seven lines shown, the rest behind "n more"; a page its link and its why; without a pick the pages'' one line' (($tpl -match 'const PICK_SHOWN = 7;') -and ($tpl -match 'lines\.slice\(0, PICK_SHOWN\)') -and ($tpl -match '`\$\{lines\.length - PICK_SHOWN\} more`') -and ($tpl -match 'el\("span", "pv-pk-f", it\.file\); a\.dataset\.lxPath = it\.file') -and ($tpl -match 'if \(!pk\) box\.appendChild\(toReadLine\(\)\);') -and ($tpl -match 'pages wait for your read'))
Check 'the code''s means beside this week''s change, "since" under them; the target''s label and its note, the axis cut past a fifth' (($tpl -match '`\$\{fmt\(m\.week\)\} a week . \$\{fmt\(m\.month\)\} a month') -and ($tpl -match '\$\("code-since"\)\.textContent = m \? `since ') -and ($tpl -match 'const room = Math\.max\(1, \(rows\.length - 1\) / 4\), cut = weeks > room;') -and ($tpl -match '`\$\{who\}''s target: \$\{fmt\(Number\(tg\.t\.lines\)\)\} on \$\{dmLong\(tg\.t\.date\)\}\$\{tg\.cut \? ` . axis cut') -and ($tpl -match '\$\("pace"\)\.textContent = tg && tg\.t\.note \? tg\.t\.note : "";'))
Check 'the target''s label above the dashed line, right-aligned to the plot''s edge, on a halo of the box''s colour' (($tpl -match 'sv\("text", \{ x: f\.L \+ f\.pw, y: Math\.max\(f\.T \+ 10, Math\.min\(f\.y\(now\), f\.y\(endVal\)\) - 8\), "text-anchor": "end", class: "pv-tlabel" \}') -and ($tpl -match 'text\.pv-tlabel \{ paint-order: stroke; stroke: var\(--cb-surface\);'))
Check 'the three figures'' grey lines spaced as the code box''s lines' (($tpl -match '<div class="pv-figs" id="tok-figs">') -and ($tpl -match '\.pv-figs \{ display: flex; flex-direction: column; gap: var\(--cb-space-2\); \}') -and ($tpl -match '\.pv-side \{[^}]*gap: var\(--cb-space-2\)'))
Check 'the tokens: three figures, today, the last seven days and since the first day, each its tokens apart in one grey line' (($tpl -match 'big\(fg\.today, "today", false\);') -and ($tpl -match 'big\(fg\.week, "the last seven days", true\);') -and ($tpl -match 'big\(fg\.all, `since ') -and ($tpl -match '`in \$\{mega\(f\.in\)\} . out \$\{mega\(f\.out\)\} . cache read \$\{mega\(f\.cache_read\)\}`'))
Check 'the tokens: by thread and passes or by model, dollars or tokens; the models in the data''s order, named as a pass names them; both kept per project' (($tpl -match 'const TOK_VIEWS = \[\["who", "thread and passes"\], \["model", "by model"\]\];') -and ($tpl -match 'if \(tok\.view === "model"\) return tokModels\(rows\)\.map\(\(m, i\) => \(\{ name: modelName\(m\)') -and ($tpl -match 'D\.tokens\.models\.map\(String\)') -and ($tpl -match 'chips\(clear\("tok-view"\), TOK_VIEWS, "view", "pv-tok-view"\);') -and ($tpl -match 'chips\(unit, \[\["usd", "dollars"\], \["tokens", "tokens"\]\], "unit", "pv-tok-unit"\);') -and ($tpl -match 'stored\("pv-tok-view"\)'))
Check 'the sessions: newest first as the data has them, twenty shown then older sessions, a click unfolds its passes; The passes one by one gone' (($tpl -match 'const SESSIONS_SHOWN = 20;') -and ($tpl -match '`older sessions . \$\{ss\.length - SESSIONS_SHOWN\}`') -and ($tpl -match 'for \(const p of items\) ul\.appendChild\(passLi\(p\)\)') -and ($tpl -notmatch 'The passes one by one'))
Check 'Parts: a step to walk again said after a picked page and an answer, before a step never run' ($tpl -match 'if \(y\.kind === "again"\) \{ ln\.append\(`walk \$\{y\.step\} again: \$\{y\.why === "failed" \? `it failed \$\{dmy\(y\.date\)\}` : "its words changed since its run"\}`\)')
Check 'the legend names every sign the table draws: each look the rows draw (the eye of a page reworked among them), the dash, the rings, the family''s arrow; a quiet row''s signs too' (($tpl -match 'const note = \(c\) =>') -and ($tpl -match 'LOOK_ORDER = \[[^\]]*"reworked"') -and ($tpl -match 'reworked: \["c-changed", "eye"') -and ($tpl -match 'if \(used\.has\("dash"\)\)') -and ($tpl -match 'if \(used\.has\("ring0"\)\)') -and ($tpl -match 'if \(used\.has\("family"\)\)') -and ($tpl -match 'add\(p, true, true\)'))
Check 'Parts: the part opens with its next thing, its words for each case' (($tpl -match 'if \(p\.yours\) box\.appendChild\(yoursLine\(p\)\);\s+const h = el\("div", "pv-one-h"\)') -and ($tpl -match '"Next for you: "') -and ($tpl -match '"nothing waits for you here"') -and ($tpl -match '`walk \$\{y\.step\}: ') -and ($tpl -match 'pv-yd\$\{on \? " is-on" : ""\}'))
$rb = [regex]::Match($tpl, '<button class="pv-refresh" id="refresh"[^>]*>')
Check 'the refresh icon: in the head beside the hour, titled, hidden in the markup, an inline SVG in the text''s colour' ($rb.Success -and ($rb.Value -match 'title="Refresh the page"') -and ($rb.Value -match '\shidden>$') -and ($tpl -match 'id="meta"></span>\s*<button class="pv-refresh"[^>]*><svg [^>]*stroke="currentColor"') -and ($tpl -match '\.pv-refresh \{[^}]*color: var\(--cb-ink-2\)') -and ($tpl -match '\.pv-refresh\[hidden\] \{ display: none; \}')) $rb.Value
Check 'the refresh icon: shown only when window.lorisseHost.refresh is a function, a click calls it and nothing else' (($tpl -match 'const h = window\.lorisseHost; return h && typeof h\.refresh === "function" \? h : null;') -and ($tpl -match 'b\.hidden = !hostRefresh\(\);') -and ($tpl -match 'addEventListener\("click", \(\) => \{ const h = hostRefresh\(\); if \(h\) h\.refresh\(\); \}\)') -and ($tpl -match 'renderHead\(\); renderRefresh\(\);'))
Check '"See what changed" on Parts drawn only inside a host, the refresh''s own: none in a browser, the link the host opens kept' ((@([regex]::Matches($tpl, 'See what changed')).Count -eq 1) -and ($tpl -match 'if \(\(lk === "changed" \|\| lk === "reworked"\) && hostRefresh\(\)\) \{ const c = el\("div", "pv-ln"\), b = el\("span", "pv-link", "See what changed .+?"\); b\.dataset\.lxPath = f; b\.dataset\.lxChanges = "1";') -and ($tpl -match 'window\.addEventListener\("load", \(\) => \{ renderRefresh\(\); renderPart\(\); \}\);'))
$eye = [regex]::Match($tpl, '(?s)<header class="pv-top">\s*(<svg class="pv-eye"[^>]*>.*?</svg>)\s*<h1 id="title">')
Check 'the agent''s eye in the head before the name: drawn inline, hidden from readers, no link, no title, no file, no colour of its own' ($eye.Success -and ($eye.Groups[1].Value -match 'aria-hidden="true"') -and ($eye.Groups[1].Value -notmatch '(?i)<a |<title|href=|src=|url\(|data:|#[0-9a-f]{3,8}\b|rgba?\(|fill="(?!none)|stroke="') -and (@([regex]::Matches($eye.Groups[1].Value, 'class="pv-eye-(on|off)"')).Count -eq 4) -and ($tpl -match '\.pv-eye \.pv-eye-off \{ stroke: var\(--cb-eye-off\); \}') -and ($tpl -match '\.pv-eye \{[^}]*color: var\(--cb-ink\);')) $(if ($eye.Success) { $eye.Groups[1].Value.Substring(0, [Math]::Min(120, $eye.Groups[1].Value.Length)) } else { 'no eye before the title' })
$script = $tpl.Substring($tpl.IndexOf('<script>'))
# the host's object is the extension's interface (window.lorisseHost), not a project's name
$scriptBare = $script -replace 'lorisseHost', 'host'
Check 'nothing of one project in the script: the agent''s name read from the data, never written' (-not ($scriptBare -match '(?i)lorisse')) (@([regex]::Matches($scriptBare, '(?i)lorisse') | ForEach-Object { $_.Value }) -join ',')
Check 'no tier word a person cannot read: no master, no hard' (-not ($tpl -match '(?i)\b(master|hard)\b'))

# -- the review: nothing of the repository read is run, nothing lost in silence ----------------------
# A throwaway repository on a branch named dev, with a review check of its own planted (it writes a marker when run),
# a pick and a row pointing outside it, a quoted path with a space, a row with a comment after it, another indent and a
# dotted name, a row it cannot read, a validation page with each verdict word, a merge and a why holding "</script".
function GitIn([string] $repo, [string[]] $a) { $null = & git.exe -C $repo -c user.name=fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false @a 2>$null }
function DataOf([string] $html) {
    $m = [regex]::Match([IO.File]::ReadAllText($html, $utf8), '(?s)<script id="data" type="application/json">(.*?)</script>')
    if (-not $m.Success) { return $null }
    try { return (ConvertFrom-Json -InputObject $m.Groups[1].Value) } catch { return $null }
}
$pl = Join-Path $base 'plant'
$marker = Join-Path $base 'planted-ran.txt'
$planted = @(('Set-Content -LiteralPath ''{0}'' -Value ran' -f $marker), 'Write-Host ''reviews: 0 file(s): planted''', 'exit 0')
Put (Join-Path $pl 'method/checks/check_reviews.ps1') $planted
Put (Join-Path $pl 'scripts/check_reviews.ps1') $planted
Put (Join-Path $pl 'status.yaml') @('parts:', '  notes: { stage: design, edits: open, path: "docs/My notes" }',
    '    dotted.part: { stage: design, edits: open, path: dotted }  # a comment after the row',
    '  verd:  { stage: design, edits: open, path: verd }', '  out:   { stage: design, edits: open, path: ../elsewhere }',
    '  broken: { stage: design, edits: open, path: broken')
Doc (Join-Path $pl 'docs/My notes/README.md') 'not yet' @('notes with a space in their folder', 'a second line')
Doc (Join-Path $pl 'dotted/README.md') 'not yet' @('the dotted part')
$verdicts = [ordered]@{ 'H-1' = 'green'; 'H-2' = 'ok, as written'; 'H-3' = 'pass'; 'H-4' = 'red'; 'H-5' = 'failed, the line missing'; 'H-6' = 'not ok'; 'H-7' = 'done' }
$vlog = @('## 5. Run log', '', '| Date | Who | Steps | Verdict | Notes |', '|---|---|---|---|---|')
foreach ($k in $verdicts.Keys) { $vlog += ('| 2026-11-18 | the owner | {0} | {1} | |' -f $k, $verdicts[$k]) }
$vlog += '| 2026-11-18 | the owner | H-8 | H-8 not run | |'
Doc (Join-Path $pl 'verd/VALIDATION.md') 'not yet' ((Steps @('H-1', 'H-2', 'H-3', 'H-4', 'H-5', 'H-6', 'H-7', 'H-8')) + @('') + $vlog)
Put (Join-Path $pl 'road.yaml') @('name: The Plant', 'agent: Tester', 'pick:', '  - { file: ../outside.md, why: "outside the repository" }', '  - { file: dotted/README.md, why: "a why with </script><b>x</b> inside" }')
Put (Join-Path $base 'outside.md') @('# outside the repository')
Put (Join-Path $base 'elsewhere/README.md') @('# another folder')
$null = & git.exe -C $pl init -q 2>$null
$null = & git.exe -C $pl symbolic-ref HEAD refs/heads/dev 2>$null
CommitAt $pl '2026-11-18T10:00:00+01:00'
GitIn $pl @('checkout', '-q', '-b', 'agent/x'); Put (Join-Path $pl 'dotted/x.txt') @('x'); CommitAt $pl '2026-11-18T11:00:00+01:00'
GitIn $pl @('checkout', '-q', 'dev'); GitIn $pl @('merge', '-q', '--no-ff', '-m', 'merge agent/x: a subject with </script><b>bold</b> in it', 'agent/x')
GitIn $pl @('checkout', '-q', '-b', 'agent/y'); Put (Join-Path $pl 'verd/y.txt') @('y'); CommitAt $pl '2026-11-18T12:00:00+01:00'
GitIn $pl @('checkout', '-q', 'dev')
# the generator run from the folder above, a relative -Root and a relative -Out
Push-Location -LiteralPath $base
$po = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $view -Json -Html -NoTokens -Root plant -Out rel-out 2>$null | ForEach-Object { "$_" })
Pop-Location
Check 'a relative -Out with -Root is read from the caller''s folder, nothing written in the repository read' ((Test-Path -LiteralPath (Join-Path $base 'rel-out/project_view.json')) -and -not (Test-Path -LiteralPath (Join-Path $pl 'rel-out')) -and -not (Test-Path -LiteralPath (Join-Path $pl 'target'))) ($po -join ' | ')
Check 'a review check planted in the repository read is never run' (-not (Test-Path -LiteralPath $marker)) 'the planted check wrote its marker'
$v = $null; $vj = Join-Path $base 'rel-out/project_view.json'; if (Test-Path -LiteralPath $vj) { $v = Get-Content -LiteralPath $vj -Raw -Encoding UTF8 | ConvertFrom-Json }
if ($v) {
    $P = @{}; foreach ($part in @($v.parts)) { $P[$part.name] = $part }
    Check 'the generator''s own review check read the repository: its pages listed, the check ok' (($v.documents.check.state -eq 'ok') -and (@($v.documents.items | Where-Object { $_.name -eq 'dotted/README.md' -and $_.state -eq 'never' }).Count -eq 1)) ("{0}; {1}" -f $v.documents.check.state, (@($v.documents.items | ForEach-Object { $_.name }) -join ','))
    $lo = @($v.pick.left_out) -join ' | '
    Check 'a pick: entry outside the repository is left out and named, in the output and on the page' (($lo -match '\.\./outside\.md \(outside the repository') -and (@($po | Where-Object { $_ -match '^pick: left out of road\.yaml: .*outside\.md' }).Count -eq 1) -and (@($v.warnings | Where-Object { "$_" -match 'outside\.md' }).Count -eq 1)) ($lo + ' || ' + ($po -join ' | '))
    Check 'a row whose path leads out of the repository is left out and named; a row it cannot read is named by its line' ((-not $P.ContainsKey('out')) -and (@($v.warnings | Where-Object { "$_" -match '^2 rows of the table could not be read: line 5 \(its path \.\./elsewhere is outside the repository\), line 6$' }).Count -eq 1) -and (@($po | Where-Object { $_ -match '^2 rows of the table could not be read' }).Count -eq 1)) ((@($v.warnings) -join ' | ') + ' || ' + ($po -join ' | '))
    Check 'a quoted path with a space is read: the part, its README, its lines' ($P.notes -and ($P.notes.path -eq 'docs/My notes') -and ($P.notes.files.readme -eq 'docs/My notes/README.md') -and ($P.notes.lines -gt 0)) $(if ($P.notes) { '{0} {1} {2}' -f $P.notes.path, $P.notes.files.readme, $P.notes.lines } else { 'no part notes' })
    Check 'a row with a comment after it, another indent and a dotted name is read' ($P.ContainsKey('dotted.part') -and $P['dotted.part'].path -eq 'dotted') (@($v.parts | ForEach-Object { $_.name }) -join ',')
    $st = @{}; foreach ($x in @($P.verd.validation.steps)) { $st[$x.id] = $x.run }
    $got = (@('H-1', 'H-2', 'H-3', 'H-4', 'H-5', 'H-6', 'H-7', 'H-8') | ForEach-Object { '{0}={1}' -f $_, $st[$_] }) -join ','
    Check 'each verdict word: green, ok and pass good; red, failed and not ok failed; a word it does not know unknown; not run none' ($got -eq 'H-1=good,H-2=good,H-3=good,H-4=failed,H-5=failed,H-6=failed,H-7=unknown,H-8=') $got
    Check 'a verdict unknown is said so, in the run''s words and its look' (($P.verd.validation.unknown -eq 1) -and ($P.verd.validation.look -eq 'run-failed') -and ($P.verd.validation.word -eq '3 failed')) ("{0} {1} '{2}'" -f $P.verd.validation.unknown, $P.verd.validation.look, $P.verd.validation.word)
    $bn = @($v.branches | ForEach-Object { '{0}={1}:{2}:{3}' -f $_.name, $_.state, (@($_.parts) -join '+'), [bool] $_.since }) -join ','
    Check 'on a branch named dev: the branch read is HEAD''s, a branch not merged in flight with its parts and its day, the merged one gone' (($v.branch -eq 'dev') -and ($bn -eq 'agent/y=waiting:verd:True')) ("{0}; {1}" -f $v.branch, $bn)
    Check 'the agent''s name and the name shown read from the road file''s agent: and name:' (($v.agent -eq 'Tester') -and ($v.by -eq 'Tester') -and ($v.project.name -eq 'The Plant')) ("{0} {1}" -f $v.agent, $v.project.name)
    Check 'the six keys the page never read are gone from the data' (@(@('head', 'exe', 'totals', 'decisions', 'activity') | Where-Object { $v.PSObject.Properties[$_] }).Count -eq 0) (@($v.PSObject.Properties | ForEach-Object { $_.Name }) -join ',')
    $d = DataOf (Join-Path $base 'rel-out/project_page.html')
    $why = $(if ($d -and $d.pick) { @($d.pick.items | Where-Object { $_.file -eq 'dotted/README.md' })[0].why } else { '' })
    $page = [IO.File]::ReadAllText((Join-Path $base 'rel-out/project_page.html'), $utf8)
    Check '"</script" in a commit subject and in a why: the data block whole, each read back as written' ($d -and ($why -eq 'a why with </script><b>x</b> inside') -and (@($d.merges | Where-Object { $_.line -eq 'a subject with </script><b>bold</b> in it' }).Count -eq 1) -and ($page -notmatch '<b>x</b>')) $(if ($d) { "why '$why'; merges " + (@($d.merges | ForEach-Object { $_.line }) -join ' | ') } else { 'the data block did not parse' })
} else { Check 'the generator ran on the planted repository' $false ($po -join ' | ') }
# with no review check of its own: the page says the check is not here and the pages' states are unknown
$lone = Join-Path $base 'lone/page'
New-Item -ItemType Directory -Path $lone -Force | Out-Null
foreach ($f in @('project_view.ps1', 'project_page.html', 'areas.ps1', 'rates.ps1')) { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $f) -Destination $lone }
$lo2 = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $lone 'project_view.ps1') -Json -NoTokens -Root $pl -Out (Join-Path $base 'lone-out') 2>$null | ForEach-Object { "$_" })
$vl = $null; $lj = Join-Path $base 'lone-out/project_view.json'; if (Test-Path -LiteralPath $lj) { $vl = Get-Content -LiteralPath $lj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'no review check of its own: said in the output and on the page, the pages'' states unknown, the planted one still not run' ($vl -and ($vl.documents.check.state -eq 'missing') -and (@($vl.warnings | Where-Object { "$_" -match 'review check is not here' }).Count -eq 1) -and (@($lo2 | Where-Object { $_ -match 'review check is not here' }).Count -eq 1) -and (@($vl.parts | Where-Object { $_.name -eq 'dotted.part' })[0].looks.readme -eq 'unknown') -and -not (Test-Path -LiteralPath $marker)) ($lo2 -join ' | ')
# a token log that fails: said, the figures of its last good run kept and dated
$fl = Join-Path $base 'failing/page'
New-Item -ItemType Directory -Path $fl -Force | Out-Null
foreach ($f in @('project_view.ps1', 'project_page.html', 'areas.ps1', 'rates.ps1')) { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $f) -Destination $fl }
Copy-Item -LiteralPath (Join-Path $root 'method/checks/check_reviews.ps1') -Destination $fl
Put (Join-Path $fl 'usage.ps1') @('Write-Host ''usage: broken on purpose''', 'exit 1')
Put (Join-Path $fl 'passes.ps1') @('exit 0')
$fo = Join-Path $base 'failing-out'
Put (Join-Path $fo 'usage.json') @('{"generated":"2026-11-01 10:00","transcripts":true,"since":"2026-11-01","days":1,"sessions":1,"rates_read":"2026-11-01","rates":{},"unpriced":[],"rows":[{"day":"2026-11-01","project":"x","model":"opus-5","messages":1,"input":1,"cache_write":0,"cache_read":0,"output":1,"cost_usd":0.01,"here":true,"pass":false}],"totals":{"messages":1,"all":2,"output":1,"cache_read":0,"cost_usd":0.01},"totals_here":{"messages":1}}')
$fo2 = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $fl 'project_view.ps1') -Json -Root $pl -Out $fo 2>$null | ForEach-Object { "$_" })
$vf = $null; $fj = Join-Path $fo 'project_view.json'; if (Test-Path -LiteralPath $fj) { $vf = Get-Content -LiteralPath $fj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'a token log that exits 1: said in the output and on the page, the figures kept with their day' ($vf -and ($vf.tokens.transcripts -eq $true) -and ($vf.tokens.failed -eq 'the token logs could not be read; these figures are of 2026-11-01 10:00') -and (@($vf.warnings | Where-Object { "$_" -match '^tokens: usage\.ps1 \(exit 1: usage: broken on purpose\) failed' }).Count -eq 1) -and (@($fo2 | Where-Object { $_ -match '^tokens: usage\.ps1 \(exit 1' }).Count -eq 1)) ($fo2 -join ' | ')

# a CSV committed counts no line in the tree nor in the weeks
$cv = Join-Path $base 'csv'
Put (Join-Path $cv 'README.md') @('# csv', 'a line')
$null = & git.exe -C $cv init -q 2>$null
CommitAt $cv '2026-11-17T10:00:00+01:00'
Put (Join-Path $cv 'data/x.csv') @(1..50 | ForEach-Object { "$_,$_" })
CommitAt $cv '2026-11-18T10:00:00+01:00'
$vc = ViewOf $cv
Check 'no name: in the road file: the name shown is the repository''s folder' ($vc -and $vc.project.name -eq 'csv') $(if ($vc) { $vc.project.name } else { 'no view' })
Check 'no agent: in the road file: the agent''s name is the agent, the kit''s one name' ($vc -and ($vc.agent -eq 'the agent') -and ($vc.by -eq 'the agent')) $(if ($vc) { '{0} {1}' -f $vc.agent, $vc.by } else { 'no view' })
Check 'a CSV committed counts no line, in the tree and in the weeks alike' ($vc -and ($vc.tree.total -eq 2) -and (@($vc.growth)[-1].total -eq 2)) $(if ($vc) { 'tree {0}, last week {1}' -f $vc.tree.total, @($vc.growth)[-1].total } else { 'no view' })

# the tokens: a cache write priced by its kind, a pass priced by its exact model, a message in two transcripts counted
# once, a transcript held by another process skipped and counted, the transcripts' folder named by CLAUDE_CONFIG_DIR
$cost = & {
    . (Join-Path $PSScriptRoot 'rates.ps1')
    $rates['t-1'] = [ordered]@{ input = 0.0; cache_write = 10.0; cache_write_5m = 4.0; cache_read = 0.0; output = 0.0 }
    $rates['t-2'] = [ordered]@{ input = 0.0; cache_write = 10.0; cache_read = 0.0; output = 0.0 }
    $split = [pscustomobject]@{ Model = 't-1'; Input = 0; CacheWrite = 1000000; CacheWrite5m = 400000; CacheRead = 0; Output = 0 }
    $whole = [pscustomobject]@{ Model = 't-1'; Input = 0; CacheWrite = 1000000; CacheRead = 0; Output = 0 }
    $old = [pscustomobject]@{ Model = 't-2'; Input = 0; CacheWrite = 1000000; CacheWrite5m = 400000; CacheRead = 0; Output = 0 }
    $u = UsageOf '{"usage":{"input_tokens":1,"cache_creation_input_tokens":1000,"cache_read_input_tokens":2,"output_tokens":3,"cache_creation":{"ephemeral_1h_input_tokens":600,"ephemeral_5m_input_tokens":400}}}'
    '{0}|{1}|{2}|{3}' -f (CostOf $split), (CostOf $whole), (CostOf $old), $u.CacheWrite5m
}
Check 'a cache write priced by its kind: the five minutes and the hour apart, a message without the split at the hour''s rate, a rate without the five minutes at the hour''s' ($cost -eq '7.6|10|10|400') "$cost"
$tokD = Join-Path $base 'tokD'
New-Item -ItemType Directory -Path $tokD -Force | Out-Null; $null = & git.exe -C $tokD init -q 2>$null
$home4 = Join-Path $base 'home4'
$pd = Join-Path $home4 ('.claude/projects/{0}' -f (Folder $tokD))
$ml = '{{"type":"assistant","sessionId":"{0}","timestamp":"2026-11-18T10:{1}:00.000Z","message":{{"id":"msg_{2}","model":"{3}","usage":{{"input_tokens":100000,"cache_creation_input_tokens":1000000,"cache_read_input_tokens":300000,"output_tokens":400000,"cache_creation":{{"ephemeral_5m_input_tokens":{4},"ephemeral_1h_input_tokens":{5}}}}}}}}}'
$launch = '{"type":"assistant","timestamp":"2026-11-18T09:00:00.000Z","message":{"content":[{"type":"tool_use","name":"Agent","input":{"description":"pass 9","prompt":"x","model":"opus"}}]}}'
$done = '{"type":"user","timestamp":"2026-11-18T11:00:00.000Z","message":{"role":"user","content":"<task-notification><task-id>t9</task-id><summary>Agent \"pass 9\" finished</summary><usage><subagent_tokens>2000</subagent_tokens><tool_uses>3</tool_uses><duration_ms>60000</duration_ms></usage></task-notification>"}}'
Put (Join-Path $pd 's5.jsonl') @($launch, ($ml -f 's5', '01', 'H1', 'claude-opus-4-8', 400000, 600000), ($ml -f 'zz', '02', 'U1', 'claude-opus-4-8', 0, 1000000), $done)
Put (Join-Path $pd 's5/subagents/agent-t9.jsonl') @(($ml -f 's5', '03', 'P1', 'claude-opus-4-8', 1000000, 0), ($ml -f 's5', '04', 'P2', 'claude-mystery-9', 1000000, 0))
Put (Join-Path $home4 '.claude/projects/C--elsewhere-copy/s6.jsonl') @(($ml -f 's5', '01', 'H1', 'claude-opus-4-8', 400000, 600000), ($ml -f 'zz', '02', 'U1', 'claude-opus-4-8', 0, 1000000))
Put (Join-Path $pd 'held.jsonl') @(($ml -f 'held', '05', 'L1', 'claude-opus-4-8', 0, 0))
$env:CLAUDE_CONFIG_DIR = Join-Path $home4 '.claude'
$hold = [IO.File]::Open((Join-Path $pd 'held.jsonl'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None)
try {
    $ul4 = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'usage.ps1') -Quiet -Root $tokD -Out (Join-Path $tokD 'out') 2>$null | ForEach-Object { "$_" }); $uc4 = $LASTEXITCODE
    $pl4 = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'passes.ps1') -Quiet -Root $tokD -Out (Join-Path $tokD 'out') 2>$null | ForEach-Object { "$_" }); $pc4 = $LASTEXITCODE
} finally { $hold.Close() }
Remove-Item Env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue
$u4 = $null; $uj = Join-Path $tokD 'out/usage.json'; if (Test-Path -LiteralPath $uj) { $u4 = Get-Content -LiteralPath $uj -Raw -Encoding UTF8 | ConvertFrom-Json }
$p4 = $null; $pj = Join-Path $tokD 'out/passes.json'; if (Test-Path -LiteralPath $pj) { $p4 = Get-Content -LiteralPath $pj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'the transcripts'' folder named by CLAUDE_CONFIG_DIR' ($u4 -and $u4.transcripts -and $u4.totals.messages -ge 1) ($ul4 -join ' | ')
Check 'a message in two transcripts counted once, for the transcript it was written in; one neither says, the first read kept and said' ($u4 -and ($u4.totals.messages -eq 4) -and ($u4.totals_here.messages -eq 3) -and ($u4.untold -eq 1) -and (@($ul4 | Where-Object { $_ -match '^usage: 1 message\(s\) found in two transcripts' }).Count -eq 1)) $(if ($u4) { 'all {0} here {1} untold {2}; {3}' -f $u4.totals.messages, $u4.totals_here.messages, $u4.untold, ($ul4 -join ' | ') } else { 'no usage.json' })
Check 'a transcript held by another process is skipped and counted in one line, the log still written' (($uc4 -eq 0) -and $u4 -and ($u4.skipped -eq 1) -and (@($ul4 | Where-Object { $_ -match '^usage: 1 transcript\(s\) skipped, held by another process: held\.jsonl$' }).Count -eq 1) -and ($pc4 -eq 0) -and (@($pl4 | Where-Object { $_ -match '^passes: 1 transcript\(s\) skipped' }).Count -eq 1)) (($ul4 + $pl4) -join ' | ')
$r48 = $null; & { . (Join-Path $PSScriptRoot 'rates.ps1'); $script:r48 = $rates['opus-4-8'] }
$w5r = $r48.cache_write; if ($r48.Contains('cache_write_5m')) { $w5r = $r48.cache_write_5m }
$wantH1 = [math]::Round((100000 * $r48.input + 400000 * $w5r + 600000 * $r48.cache_write + 300000 * $r48.cache_read + 400000 * $r48.output) / 1e6, 2)
$h1 = $null; if ($u4) { $h1 = @($u4.rows | Where-Object { $_.here -and -not $_.pass })[0] }
Check 'usage.json: a message''s five-minute write beside its total, priced by its kind' ($h1 -and ($h1.cache_write -eq 1000000) -and ($h1.cache_write_5m -eq 400000) -and ([math]::Abs($h1.cost_usd - $wantH1) -lt 0.006)) $(if ($h1) { '{0} {1} {2} want {3}' -f $h1.cache_write, $h1.cache_write_5m, $h1.cost_usd, $wantH1 } else { 'no row' })
$wantP = [math]::Round((100000 * $r48.input + 1000000 * $w5r + 300000 * $r48.cache_read + 400000 * $r48.output) / 1e6, 2)
$p9 = $null; if ($p4) { $p9 = @($p4.rows | Where-Object { $_.pass -eq 'pass 9' })[0] }
Check 'a pass priced by each message''s exact model: an unknown one at $0, named in passes.json and in the same warning line' ($p9 -and ($p9.model -eq 'opus') -and ([math]::Abs($p9.usd - $wantP) -lt 0.006) -and ($p9.cache_write_5m -eq 2000000) -and ((@($p4.unpriced) -join ',') -eq 'mystery-9') -and (@($pl4 | Where-Object { $_ -eq 'rates: no rate for mystery-9, counted at $0' }).Count -eq 1)) $(if ($p9) { '{0} {1} want {2}; {3}' -f $p9.model, $p9.usd, $wantP, ($pl4 -join ' | ') } else { 'no pass 9; ' + ($pl4 -join ' | ') })

# -- the colour check over throwaway pages -----------------------------------------------------------------------
$colours = Join-Path $root 'method/gate/check_colours.ps1'
$tokens = @(':root {', '  --cb-ink: #e6f1fa;', '  --cb-soft: rgba(1, 2, 3, .4);', '}', '@media (prefers-color-scheme: light) {', '  :root:not([data-theme="dark"]) {', '    --cb-ink: #1c2733;', '  }', '}', ':root[data-theme="light"] {', '  --cb-ink: #1c2733;', '}')
$fc = Join-Path $base 'colours-ok'
Put (Join-Path $fc 'page/a.css') ($tokens + @('.a { color: var(--cb-ink); }'))
Put (Join-Path $fc 'other/media/b.css') @('.b { color: #fff; }')
$cl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $colours -Root $fc 2>$null); $code = $LASTEXITCODE
Check 'the colour check: literals in the tokens only is green' ($code -eq 0) ("exit $code")
Check 'the colour check: page/ only, a folder beside it never read' ((@($cl | Where-Object { "$_" -match '^colours: page/: 1 files read, no colour literal' }).Count -eq 1) -and (@($cl | Where-Object { "$_" -match 'other/' }).Count -eq 0)) ($cl -join ' | ')
$fr = Join-Path $base 'colours-red'
Put (Join-Path $fr 'page/a.css') ($tokens + @('.a { color: #fff; background: hsl(10, 20%, 30%); }', '.b { --cb-key: #abcdef; }'))
Put (Join-Path $fr 'page/b.html') @('<p>&#123; #cards</p>', '<script>const c = "rgb(1, 2, 3)";</script>')
$cl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $colours -Root $fr 2>$null); $code = $LASTEXITCODE
Check 'the colour check: a literal outside the tokens is red, each line named' (($code -eq 1) -and (@($cl | Where-Object { "$_" -match '^\s+page/' }).Count -eq 3)) ("exit $code; " + ($cl -join ' | '))

if ($null -ne $prevConfig) { $env:CLAUDE_CONFIG_DIR = $prevConfig }
if ($script:failed) { Write-Host ("page: {0} of {1} checks failed (the fixtures kept: {2})" -f $script:failed, $script:n, $base); exit 1 }
# a green run takes its fixtures away (a worktree of a fixture first, so git lets the folder go)
$null = & git.exe -C (Join-Path $base 'tabs') worktree remove --force (Join-Path $base 'tabs-run') 2>$null
Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ("page: ALL GREEN ({0} checks)" -f $script:n)
exit 0
