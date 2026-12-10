<#
.SYNOPSIS
    The cases of disk.ps1's branches and worktrees over made-up repositories under target/disk-test/.

.DESCRIPTION
    Builds two repositories: one with a merged branch, an unmerged one, a branch at the default
    branch's tip, a clean worktree of a merged branch, a merged worktree with an unsaved file, a
    fresh worktree with no commit of its own and a worktree whose folder was deleted; one with nothing but its main branch. The worktrees carry a
    target/ of known size, and two made-up cargo folders a registry and git checkouts of known
    size. Runs disk.ps1 -Repos -CargoHome on them (the code folder's build folders are never
    measured nor pruned that way), first alone, then with every argument it takes (-Prune, -Hard):
    the report removes nothing, every folder, branch and worktree entry still there; then the remover,
    prune.ps1, with -Hard, then on the bare repository alone (no pass working), and checks what is
    printed, what a prune frees against what it announced, and what is left on disk. Both scripts
    refuse a folder outside the test's made-up ones. Last, a copy of the skill in a made-up repository of its
    own, run without -Repos: without local/repositories.txt it walks its own repository alone, with two
    repositories marked disk in it it walks them too and measures their build folders. Ends on `disk: ALL GREEN (<n> cases)`;
    exit 1 on a failed case.

.PARAMETER Root
    The repository whose target/ holds the made-up folders. Default: the one this skill belongs to
    (repo_root.ps1).

.NOTES
    Windows PowerShell 5.1, git. Writes under target/disk-test/ only.
#>
[CmdletBinding()]
param([string] $Root)

$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'repo_root.ps1')
$repoRoot = Get-SkillRepo $PSScriptRoot
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
if (-not $repoRoot) { Write-Output 'disk: the repository of this skill not found, give -Root'; exit 1 }
$disk = Join-Path $PSScriptRoot 'disk.ps1'
$base = Join-Path $repoRoot 'target\disk-test'
if (Test-Path -LiteralPath $base) {
    # A worktree's files can be read-only: clear the flag before the folder goes.
    Get-ChildItem -LiteralPath $base -Recurse -Force -File | ForEach-Object { $_.Attributes = 'Normal' }
    Remove-Item -LiteralPath $base -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $base | Out-Null

function G([string] $dir, [string[]] $a) {
    $out = & git -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false -c core.autocrlf=false -C $dir @a 2>&1
    if ($LASTEXITCODE -ne 0) { throw ('git {0} failed in {1}: {2}' -f ($a -join ' '), $dir, (@($out) -join ' ')) }
    return @($out | ForEach-Object { "$_" })
}
function Commit([string] $dir, [string] $file) {
    [IO.File]::WriteAllText((Join-Path $dir $file), $file)
    [void](G $dir @('add', $file))
    [void](G $dir @('commit', '-q', '-m', $file))
}

# -- The made-up repositories -----------------------------------------------------------------
$r1 = Join-Path $base 'full'
$r2 = Join-Path $base 'bare'
New-Item -ItemType Directory -Force -Path $r1, $r2 | Out-Null
foreach ($r in $r1, $r2) {
    [void](G $r @('init', '-q', '-b', 'main'))
    # The build folder is ignored, as in the real repositories: a worktree with one is still clean.
    [IO.File]::WriteAllText((Join-Path $r '.gitignore'), "target/`n")
    [void](G $r @('add', '.gitignore'))
    Commit $r 'readme.txt'
}
# A file of a known size: the sizes are hundredths of a GB, as the table prints them.
$unit = [long][math]::Floor(1GB / 100)
function Fill([string] $dir, [long] $bytes) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $f = [IO.File]::Create((Join-Path $dir 'blob.bin')); $f.SetLength($bytes); $f.Close()
}
function BytesOf([string] $p) {
    if (-not (Test-Path -LiteralPath $p)) { return [double] 0 }
    return [double] (Get-ChildItem -LiteralPath $p -Recurse -Force -File | Measure-Object -Property Length -Sum).Sum
}
$cargo1 = Join-Path $base 'cargo1'
$cargo2 = Join-Path $base 'cargo2'
foreach ($c in $cargo1, $cargo2) {
    foreach ($sub in 'registry\cache', 'registry\src', 'git\checkouts', 'git\db') { Fill (Join-Path $c $sub) $unit }
}

[void](G $r1 @('checkout', '-q', '-b', 'done-b')); Commit $r1 'done.txt'
[void](G $r1 @('checkout', '-q', 'main')); [void](G $r1 @('merge', '-q', '--no-ff', '-m', 'merge done-b', 'done-b'))
[void](G $r1 @('checkout', '-q', '-b', 'open-b')); Commit $r1 'open.txt'
[void](G $r1 @('checkout', '-q', 'main'))
$wtClean = Join-Path $base 'wt-clean'
$wtDirty = Join-Path $base 'wt-dirty'
$wtGone = Join-Path $base 'wt-gone'
[void](G $r1 @('worktree', 'add', '-q', '-b', 'clean-b', $wtClean)); Commit $wtClean 'clean.txt'
[void](G $r1 @('worktree', 'add', '-q', '-b', 'dirty-b', $wtDirty)); Commit $wtDirty 'dirty.txt'
[void](G $r1 @('worktree', 'add', '-q', '-b', 'gone-b', $wtGone)); Commit $wtGone 'gone.txt'
[void](G $r1 @('merge', '-q', '--no-ff', '-m', 'merge the worktrees', 'clean-b', 'dirty-b', 'gone-b'))
[void](G $r1 @('branch', 'fresh-b'))
$wtNew = Join-Path $base 'wt-new'
[void](G $r1 @('worktree', 'add', '-q', '-b', 'new-b', $wtNew))
[IO.File]::WriteAllText((Join-Path $wtDirty 'unsaved.txt'), 'not committed')
Remove-Item -LiteralPath $wtGone -Recurse -Force
# The build folders: two hundredths of a GB in the worktree a prune removes, one in a worktree it leaves.
Fill (Join-Path $wtClean 'target\debug') (2 * $unit)
Fill (Join-Path $wtDirty 'target\debug') $unit

function Run([string] $repos, [string] $cargo, [string[]] $extra) {
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $disk -Repos $repos -CargoHome $cargo @extra 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
# The remover, prune.ps1, run the same way: only ever on the made-up repositories and cargo folders.
$prune = Join-Path $PSScriptRoot 'prune.ps1'
function RunPrune([string] $repos, [string] $cargo, [string[]] $extra) {
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $prune -Repos $repos -CargoHome $cargo @extra 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
# Every folder and branch of the made-up repositories and cargo folders, as text: the same before and after a
# report means it removed nothing.
function Snapshot() {
    $files = @(Get-ChildItem -LiteralPath $base -Recurse -Force -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\\.git\\' } | ForEach-Object { $_.FullName.Substring($base.Length) } | Sort-Object)
    $refs = @(Branches $r1) + @(Branches $r2) + @(G $r1 @('worktree', 'list', '--porcelain'))
    return (($files + $refs) -join "`n")
}
$both = '{0},{1}' -f $r1, $r2
function Has($r, [string] $pattern) { return [bool](@($r.lines | Where-Object { $_ -match $pattern }).Count) }
# The number of the line `prune would free about <n> GB`, whatever the decimal mark; -1 when missing.
function WouldFree($r) {
    foreach ($l in $r.lines) {
        if ($l -match '^prune would free about ([\d.,]+) GB( \(with -Hard about [\d.,]+ GB\))?$') { return [double]::Parse(($Matches[1] -replace ',', '.'), [Globalization.CultureInfo]::InvariantCulture) }
    }
    return -1
}
function Freed([double] $before, [double] $after) { return [math]::Round(($before - $after) / 1GB, 2) }
function Branches([string] $dir) { return @(G $dir @('branch', '--format=%(refname:short)')) }
$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok) {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: ' + $name) }
}

# -- The ways in: a default folder or a test's made-up one, nothing else ---------------------
$r = Run $env:SystemRoot $cargo1 @()
Case 'ways in: -Repos outside a test folder is refused with one line, nothing measured' ($r.code -eq 1 -and (Has $r '^disk: -Repos .* refused') -and -not (Has $r '^Branches and worktrees'))
$r = Run $r1 (Join-Path $repoRoot 'target') @()
Case 'ways in: -CargoHome outside a test folder is refused with one line' ($r.code -eq 1 -and (Has $r '^disk: -CargoHome .* refused'))
# A made-up folder beside the test's, never a repository: a run that slipped through would find nothing to prune.
$r = Run (Join-Path $base '..\disk-test-not\full') $cargo1 @()
Case 'ways in: a test folder left by .. is refused, the path resolved first' ($r.code -eq 1 -and (Has $r '^disk: -Repos .* refused') -and -not (Has $r '^Branches and worktrees'))
# The remover takes the same ways in: a folder that does not exist beside the test's, so a run that slipped
# through would find nothing to remove.
$r = RunPrune (Join-Path $base '..\disk-test-not\full') (Join-Path $base '..\disk-test-not\cargo') @('-Hard')
$okWay = ($r.code -eq 1 -and (Has $r '^disk: -Repos .* refused') -and -not (Has $r '^Branches and worktrees') -and -not (Has $r 'Pruning'))
Case 'ways in: the remover refuses a folder outside the test''s the same way, nothing measured nor removed' $okWay
if (-not $okWay) { Write-Output ('    the remover said (exit {0}): {1}' -f $r.code, ($r.lines -join ' // ')) }
$r = RunPrune $r2 (Join-Path $base '..\disk-test-not\cargo') @()
Case 'ways in: the remover refuses a cargo folder outside the test''s, nothing removed' ($r.code -eq 1 -and (Has $r '^disk: -CargoHome .* refused') -and (Has $r '^prune: the report did not reach its end; nothing removed$') -and -not (Has $r 'Pruning'))

# -- The report -------------------------------------------------------------------------------
$r = Run $both $cargo1 @()
Case 'the table: the worktrees a prune removes are measured with their build folder, the ones it leaves on their own row' ((Has $r '^full worktrees to remove \(1\) +0[.,]02 GB   Prune') -and (Has $r '^full worktrees left \(2\) +0[.,]01 GB   never'))
Case 'the table: a pass working, the line says what a prune frees without the registry, and why it is left' ((WouldFree $r) -eq 0.02 -and (Has $r '^~/\.cargo/registry/cache +0[.,]01 GB   Prune, unless a pass is working$') -and (Has $r '^prune would leave the cargo registry: a pass is working in .*wt-dirty.*wt-new'))
Case 'the report: a repository with nothing is one line of counts' ((Has $r '^bare \(main\): 0 merged branches, 0 other worktrees, 0 stale$') -and -not (Has $r '^  .*\\bare'))
Case 'the report: the merged branch is listed, the unmerged one is not' ((Has $r '^  branch +done-b +merged$') -and -not (Has $r 'open-b'))
Case 'the report: a branch or a worktree at the tip is named, no commit of its own' ((Has $r '^  branch +fresh-b +at the tip of main, no commit of its own: kept$') -and (Has $r '^  worktree +new-b +no commit of its own, clean '))
Case 'the report: the worktrees with their branch, merged, clean or unsaved' ((Has $r '^  worktree +clean-b +merged, clean ') -and (Has $r '^  worktree +dirty-b +merged, unsaved files '))
Case 'the report: the worktree whose folder is gone is stale' ((Has $r '^full \(main\): 3 merged branches, 3 other worktrees, 1 stale$') -and (Has $r '^  stale +.*gone.* folder gone$'))
Case 'the report removes nothing' ($r.code -eq 0 -and (Test-Path -LiteralPath $wtClean) -and (@(Branches $r1) -contains 'done-b') -and -not (Has $r 'Pruning'))
# The report given every argument it takes (-Prune, -Hard, -Repos, -CargoHome) still removes nothing: every
# folder, file, branch and worktree entry is there after it, and one line says the remover is another script.
$snapBefore = Snapshot
$r = Run $both $cargo1 @('-Prune', '-Hard')
$snapAfter = Snapshot
Case 'the report with every argument: every folder, branch and worktree still there' ($r.code -eq 0 -and $snapBefore -eq $snapAfter -and (Test-Path -LiteralPath $wtClean) -and (Test-Path -LiteralPath (Join-Path $cargo1 'registry\cache\blob.bin')) -and (@(Branches $r1) -contains 'done-b'))
Case 'the report with every argument: it says it removes nothing and prints no prune' ((Has $r '^disk: the report removes nothing.*prune\.ps1') -and -not (Has $r 'Pruning') -and -not (Has $r '^  (removed|deleted|pruned) '))
$snapBefore = Snapshot
$r = Run $r2 $cargo2 @('-Prune')
Case 'the report with -Prune, no pass working: the cargo folder and the bare repository untouched' ($r.code -eq 0 -and $snapBefore -eq (Snapshot) -and (Test-Path -LiteralPath (Join-Path $cargo2 'registry\cache\blob.bin')))

# -- The clean, by the remover ----------------------------------------------------------------
$before = BytesOf $base
$r = RunPrune $both $cargo1 @('-Hard')
$freed = Freed $before (BytesOf $base)
$after = Branches $r1
$wtList = @(G $r1 @('worktree', 'list', '--porcelain'))
Case 'prune: the merged branch is deleted, the unmerged one left as not merged' ((-not ($after -contains 'done-b')) -and ($after -contains 'open-b') -and (Has $r '^  left branch open-b of full: not merged$'))
Case 'prune: the clean worktree of a merged branch goes, then its branch' ((-not (Test-Path -LiteralPath $wtClean)) -and (-not ($after -contains 'clean-b')))
Case 'prune: the worktree with an unsaved file stays, named' ((Test-Path -LiteralPath (Join-Path $wtDirty 'unsaved.txt')) -and ($after -contains 'dirty-b') -and (Has $r '^  left worktree .*wt-dirty: unsaved files$'))
Case 'prune: the stale entry is pruned and its branch deleted' ((-not (@($wtList) -match 'wt-gone')) -and (-not ($after -contains 'gone-b')))
Case 'prune: the default branch, the branch at the tip and the bare repository untouched' (($after -contains 'main') -and ($after -contains 'fresh-b') -and (@(Branches $r2).Count -eq 1))
Case 'prune: a fresh worktree with no commit of its own stays, named' ((Test-Path -LiteralPath $wtNew) -and ($after -contains 'new-b') -and (Has $r '^  left worktree .*wt-new: no commit of its own yet$'))
Case 'prune: one end line with the counts and the reasons' (Has $r '^branches and worktrees: 3 branches deleted, 1 worktrees removed, 1 stale entries pruned, 4 left \(1 unsaved files, 2 no commit of its own yet, 1 not merged\)$')
Case 'prune: -Hard changes nothing here and removes nothing outside the made-up folders' ($r.code -eq 0 -and -not (Has $r '^\S+ target/') -and -not (Has $r '^  removed (?!.*disk-test)'))
Case 'prune: frees what the line announced, the removed worktree''s build folder with it' ((WouldFree $r) -eq 0.02 -and $freed -eq 0.02)
Case 'prune: a pass working, the cargo registry and git checkouts stay, -Hard or not, and the line says why' ((Test-Path -LiteralPath (Join-Path $cargo1 'registry\cache\blob.bin')) -and (Test-Path -LiteralPath (Join-Path $cargo1 'registry\src\blob.bin')) -and (Test-Path -LiteralPath (Join-Path $cargo1 'git\checkouts\blob.bin')) -and (Has $r '^  left the cargo registry: a pass is working in .*wt-dirty'))

# -- No pass working: the bare repository alone ----------------------------------------------
$before = BytesOf $base
$r = RunPrune $r2 $cargo2 @()
$freed = Freed $before (BytesOf $base)
Case 'prune: no pass working, the cargo registry and git checkouts go, the clones stay, and it frees what the line announced' ((-not (Test-Path -LiteralPath (Join-Path $cargo2 'registry\cache'))) -and (-not (Test-Path -LiteralPath (Join-Path $cargo2 'registry\src'))) -and (-not (Test-Path -LiteralPath (Join-Path $cargo2 'git\checkouts'))) -and (Test-Path -LiteralPath (Join-Path $cargo2 'git\db\blob.bin')) -and -not (Has $r 'left the cargo registry') -and (WouldFree $r) -eq 0.03 -and $freed -eq 0.03)

# -- The repositories walked: this skill's own, and the ones its local/repositories.txt marks disk --
# A copy of the skill in a made-up repository of its own (a git repository, so git never reads the one around it),
# run without -Repos; the cargo folders a test's, ~/.rustup and ~/.cargo/bin not measured with -CargoHome.
$lay = Join-Path $base 'layout'
$layScripts = Join-Path $lay 'claude-code\skills\disk\scripts'
New-Item -ItemType Directory -Force -Path $layScripts, (Join-Path $lay 'method'), (Join-Path $lay 'local') | Out-Null
foreach ($s in 'disk.ps1', 'repo_root.ps1') { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $s) -Destination $layScripts }
[void](G $lay @('init', '-q', '-b', 'main'))
Commit $lay 'readme.txt'
Fill (Join-Path $r2 'target\debug\incremental') $unit
function RunLayout() {
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $layScripts 'disk.ps1') -CargoHome $cargo1 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
$r = RunLayout
Case 'no repositories file: this repository alone is walked, no build folder measured' ($r.code -eq 0 -and (Has $r '^layout \(main\): ') -and -not (Has $r '^(full|bare) \(main\)') -and -not (Has $r ' target/') -and -not (Has $r '^~/\.rustup'))
[IO.File]::WriteAllText((Join-Path $lay 'local\repositories.txt'), ("# made up`n{0} | disk`n{1}`n{2} | pull, memory`n" -f $r1, $r2, (Join-Path $base 'cargo2')))
$r = RunLayout
Case 'two repositories marked disk: both walked with this one, their build folders measured, the one not marked left out' ($r.code -eq 0 -and (Has $r '^layout \(main\): ') -and (Has $r '^full \(main\): ') -and (Has $r '^bare \(main\): ') -and (Has $r '^bare target/debug/incr\. +0[.,]01 GB   Prune$') -and (Has $r '^full target/ ') -and -not (Has $r 'cargo2'))

if ($script:failed.Count) {
    Write-Output ($r.lines -join "`n")
    Write-Output ('disk: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('disk: ALL GREEN ({0} cases)' -f $script:cases)
exit 0
