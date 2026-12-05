<#
.SYNOPSIS
    Disk keeper for the Rust and Node builds: reports the folders that grow, and prunes the
    ones that are safe to drop (everything it removes is rebuilt or re-downloaded on demand).
    Then the branches and worktrees of each repository: the local branches merged into the
    default branch, the worktrees besides the main one, the worktree entries whose folder is gone.

.DESCRIPTION
    The repositories: the one this skill belongs to (found from the script's own folder by repo_root.ps1,
    through the install's junction or the plugin's skills/) and the ones its me/repositories.txt marks `disk`,
    whose build folders (target/, node_modules/) are measured too; without the file, this repository alone.
    A branch at the very tip of the default branch has no commit of its own yet (a pass just launched): it is
    listed, never pruned.
      disk.ps1            report only
      disk.ps1 -Prune     report, then prune the safe folders, the merged branches (git branch -d,
                          the safe delete), the clean worktrees of a merged branch (their target/ goes
                          with them), the stale entries
      disk.ps1 -Prune -Hard   also `cargo clean` every listed repository's target/ (a full rebuild);
                          -Hard changes nothing for the branches and worktrees
      disk.ps1 -Repos <folder>,<folder>   the branches and worktrees of these repositories only:
                          no build folder of a repository is measured nor pruned (the test's way in)
      disk.ps1 -CargoHome <folder>   the cargo registry and git checkouts read from this folder
                          instead of ~/.cargo, ~/.rustup and ~/.cargo/bin not measured (the test's way in)
      Both ways in take only the defaults or a folder under target\disk-test; any other is refused.
    The table measures every folder a prune deletes, the worktrees it removes among them, and says
    what a prune would free. While a walked repository has a worktree the prune leaves (a pass is
    working there), the shared cargo registry and git checkouts are left, -Hard or not.
#>
param([switch]$Prune, [switch]$Hard, [string[]]$Repos, [string]$CargoHome)
$ErrorActionPreference = 'SilentlyContinue'
$home_ = $env:USERPROFILE
. (Join-Path $PSScriptRoot 'repo_root.ps1')
$agentRepo = Get-SkillRepo $PSScriptRoot

# The owner's other repositories (me/repositories.txt): one folder a line, then ` | ` and its uses; none without the file.
function Read-Repositories([string] $file) {
  if (-not (Test-Path -LiteralPath $file)) { return }
  foreach ($l in [IO.File]::ReadAllLines($file)) {
    $t = $l.Trim()
    if (-not $t -or $t.StartsWith('#')) { continue }
    $cut = $t -split '\s+\|\s+', 2
    $uses = if ($cut.Count -gt 1) { @($cut[1] -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) } else { @('pull', 'disk', 'memory') }
    [pscustomobject] @{ folder = $cut[0].Trim().TrimEnd('\', '/').Replace('/', '\'); uses = $uses }
  }
}
$builds = @()
if ($agentRepo) { $builds = @(Read-Repositories (Join-Path $agentRepo 'me\repositories.txt') | Where-Object { $_.uses -contains 'disk' } | ForEach-Object { $_.folder }) }

function Bytes([string]$p) {
  if (-not (Test-Path -LiteralPath $p)) { return [double]0 }
  $b = (Get-ChildItem -LiteralPath $p -Recurse -Force -File | Measure-Object -Property Length -Sum).Sum
  return [double]$b
}
function GB([double]$b) { return [math]::Round($b / 1GB, 2) }
function Row([string]$name, [double]$bytes, [string]$prune) {
  '{0,-34} {1,8} GB   {2}' -f $name, (GB $bytes), $prune
}
# Why a prune leaves a worktree, or nothing when it removes it.
function LeftReason($w) {
  if (-not $w.branch) { return 'detached, no branch' }
  if (-not $w.merged) { return 'branch not merged' }
  if ($w.atTip) { return 'no commit of its own yet' }
  if ($w.dirty) { return 'unsaved files' }
  return $null
}

# -- The branches and worktrees of one repository --------------------------------------------
function GitOut([string]$repo, [string[]]$a) {
  # SilentlyContinue would drop git's stderr lines (the dry run's, a refusal's): kept here.
  $ErrorActionPreference = 'Continue'
  $out = & git -C $repo @a 2>&1
  $script:gitCode = $LASTEXITCODE
  return @($out | ForEach-Object { "$_" })
}
function Get-Default([string]$repo) {
  $h = @(GitOut $repo @('symbolic-ref', '--quiet', '--short', 'refs/remotes/origin/HEAD'))
  $names = @()
  if ($script:gitCode -eq 0 -and $h.Count) { $names += ($h[0] -replace '^origin/', '') }
  $names += 'main', 'master'
  foreach ($b in $names) {
    [void](GitOut $repo @('rev-parse', '--verify', '--quiet', "refs/heads/$b"))
    if ($script:gitCode -eq 0) { return $b }
  }
  return $null
}
function Get-RepoState([string]$repo) {
  [void](GitOut $repo @('rev-parse', '--git-dir'))
  if ($script:gitCode -ne 0) { return $null }
  $default = Get-Default $repo
  # The worktrees: the first block of the porcelain list is the main one.
  $list = New-Object System.Collections.ArrayList
  $cur = $null
  foreach ($l in (GitOut $repo @('worktree', 'list', '--porcelain'))) {
    if ($l -like 'worktree *') { $cur = @{ path = $l.Substring(9); branch = ''; detached = $false }; [void]$list.Add($cur) }
    elseif ($l -like 'branch refs/heads/*' -and $cur) { $cur.branch = $l.Substring(18) }
    elseif ($l -eq 'detached' -and $cur) { $cur.detached = $true }
  }
  $main = if ($list.Count) { $list[0] } else { @{ path = $repo; branch = '' } }
  $name = Split-Path -Leaf ($main.path -replace '/', '\')
  $state = [ordered]@{ repo = $repo; name = $name; default = $default; main = $main.path; branches = @(); worktrees = @(); stale = @() }
  if (-not $default) { return $state }
  $defaultTip = @(GitOut $repo @('rev-parse', "refs/heads/$default"))[0]
  $merged = @(@(GitOut $repo @('branch', '--merged', $default, '--format=%(refname:short)')) | Where-Object { $_ })
  $mergedSet = @{}; foreach ($b in $merged) { $mergedSet[$b] = $true }
  # The worktrees besides the main one whose folder is still there; a gone folder is a stale entry.
  $held = @{}
  if ($main.branch) { $held[$main.branch] = 'main' }
  $wts = @()
  for ($i = 1; $i -lt $list.Count; $i++) {
    $w = $list[$i]
    if (-not (Test-Path -LiteralPath $w.path)) { continue }
    $dirty = @(@(GitOut $w.path @('status', '--porcelain')) | Where-Object { $_ })
    $atTip = $false
    if ($w.branch) { $held[$w.branch] = $w.path; $atTip = (@(GitOut $repo @('rev-parse', "refs/heads/$($w.branch)"))[0] -eq $defaultTip) }
    $wts += [pscustomobject]@{ path = $w.path; branch = $w.branch; merged = [bool]($w.branch -and $mergedSet[$w.branch]); atTip = $atTip; dirty = [bool]@($dirty).Count }
  }
  $state.worktrees = $wts
  $state.stale = @(@(GitOut $repo @('worktree', 'prune', '--dry-run')) | Where-Object { $_ -match '^Removing ' } | ForEach-Object { $_ -replace '^Removing ', '' -replace ':.*$', '' })
  # The merged branches: the default and every branch checked out in a live worktree left out.
  $all = @(@(GitOut $repo @('branch', '--format=%(refname:short)')) | Where-Object { $_ -and -not $_.StartsWith('(') })
  $state.branches = @(foreach ($b in $all) {
    if ($b -eq $default -or $held.ContainsKey($b)) { continue }
    $tip = @(GitOut $repo @('rev-parse', "refs/heads/$b"))[0]
    [pscustomobject]@{ name = $b; merged = [bool]$mergedSet[$b]; atTip = ($tip -eq $defaultTip) }
  })
  return $state
}
function Show-RepoState($s) {
  if (-not $s.default) { '{0}: no main or master branch, nothing checked' -f $s.name; return }
  $m = @($s.branches | Where-Object { $_.merged })
  '{0} ({1}): {2} merged branches, {3} other worktrees, {4} stale' -f $s.name, $s.default, $m.Count, @($s.worktrees).Count, @($s.stale).Count
  foreach ($b in $m) {
    $why = if ($b.atTip) { "at the tip of $($s.default), no commit of its own: kept" } else { 'merged' }
    '  branch    {0,-36} {1}' -f $b.name, $why
  }
  foreach ($w in $s.worktrees) {
    $br = if ($w.branch) { $w.branch } else { '(detached)' }
    $mg = if ($w.atTip) { 'no commit of its own' } elseif ($w.merged) { 'merged' } else { 'not merged' }
    $dt = if ($w.dirty) { 'unsaved files' } else { 'clean' }
    '  worktree  {0,-36} {1}, {2}   {3}' -f $br, $mg, $dt, $w.path
  }
  foreach ($x in $s.stale) { '  stale     {0,-36} folder gone' -f $x }
}

# Under -File the list comes as one string: the commas split it.
$repoList = if ($Repos) { @($Repos | ForEach-Object { $_ -split ',' } | Where-Object { $_ }) } else { @(@($builds) + @($agentRepo) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }) }

$cargo = if ($CargoHome) { $CargoHome } elseif (-not $Repos) { "$home_\.cargo" } else { $null }

# The two ways in take a default folder or a test's made-up one only (a folder under
# target\disk-test, where test_disk.ps1 builds its repositories): any other folder is refused
# before anything is measured, so a pre-approved call never prunes elsewhere.
function Test-WayIn([string]$p, [string[]]$defaults) {
  if ($p -match '(^|[\\/])[^\\/\s]{1,6}~\d' -or $p -match '(?i)::\$|:\$DATA' -or $p -match '^(\\\\|//)') { return $false }
  try { $full = [IO.Path]::GetFullPath(($p -replace '^/([A-Za-z])/', '$1:/')).TrimEnd('\') } catch { return $false }
  foreach ($d in $defaults) { if ($d -and $full.Equals(([IO.Path]::GetFullPath($d)).TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase)) { return $true } }
  return ($full -match '(?i)\\target\\disk-test(\\|$)')
}
if ($Repos) {
  foreach ($r in $repoList) {
    if (-not (Test-WayIn $r (@($builds) + @($agentRepo)))) { "disk: -Repos $r refused: only the default repositories or a test folder under target\disk-test"; exit 1 }
  }
}
if ($CargoHome -and -not (Test-WayIn $CargoHome @("$home_\.cargo"))) { "disk: -CargoHome $CargoHome refused: only ~/.cargo or a test folder under target\disk-test"; exit 1 }

# The repositories first: the table needs the worktrees a prune removes and the ones it leaves.
$states = @(); $notRepo = @()
foreach ($r in $repoList) {
  $s = Get-RepoState $r
  if ($s) { $states += $s } else { $notRepo += $r }
}
# A worktree the prune leaves is a pass working (or waiting): its builds need the shared registry.
$working = @(foreach ($s in $states) { foreach ($w in $s.worktrees) { if (LeftReason $w) { $w.path } } })
$spare = [bool]$working.Count

# The table: p = a prune removes it, h = a prune with -Hard removes it.
$rows = @()
function AddRow([string]$name, [double]$bytes, [string]$by, [bool]$p, [bool]$h) {
  $script:rows += [pscustomobject]@{ name = $name; bytes = $bytes; by = $by; p = $p; h = $h }
}
if (-not $Repos) {
  foreach ($b in $builds) {
    $n = Split-Path -Leaf $b
    AddRow "$n target/"            (Bytes "$b\target")                     'Hard: cargo clean' $false $true
    AddRow "$n target/debug/incr." (Bytes "$b\target\debug\incremental")   'Prune' $true $false
    # node_modules at the root or one folder down (an app/ beside the crates): rebuilt by npm ci only
    $nm = @((Join-Path $b 'node_modules')) + @(Get-ChildItem -LiteralPath $b -Directory -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName 'node_modules' })
    foreach ($m in @($nm | Where-Object { Test-Path -LiteralPath $_ })) {
      AddRow ('{0} {1}' -f $n, ($m.Substring($b.Length + 1) -replace '\\', '/')) (Bytes $m) 'never (npm ci)' $false $false
    }
  }
}
foreach ($s in $states) {
  $gone = @($s.worktrees | Where-Object { -not (LeftReason $_) })
  $kept = @($s.worktrees | Where-Object { LeftReason $_ })
  if ($gone.Count) {
    $b = 0; foreach ($w in $gone) { $b += Bytes $w.path }
    AddRow ('{0} worktrees to remove ({1})' -f $s.name, $gone.Count) $b 'Prune: merged, clean, target/ too' $true $true
  }
  if ($kept.Count) {
    $b = 0; foreach ($w in $kept) { $b += Bytes $w.path }
    AddRow ('{0} worktrees left ({1})' -f $s.name, $kept.Count) $b 'never (a pass is working)' $false $false
  }
}
if ($cargo) {
  AddRow '~/.cargo/registry/cache'  (Bytes "$cargo\registry\cache")  'Prune, unless a pass is working' (-not $spare) (-not $spare)
  AddRow '~/.cargo/registry/src'    (Bytes "$cargo\registry\src")    'Prune, unless a pass is working' (-not $spare) (-not $spare)
  AddRow '~/.cargo/git/checkouts'   (Bytes "$cargo\git\checkouts")   'Prune, unless a pass is working' (-not $spare) (-not $spare)
}
if (-not $Repos -and -not $CargoHome) {
  AddRow '~/.rustup'                (Bytes "$home_\.rustup")           'never (the toolchain)' $false $false
  AddRow '~/.cargo/bin'             (Bytes "$home_\.cargo\bin")        'never (cargo, tauri)' $false $false
}
if ($rows.Count) {
  '{0,-34} {1,11}   {2}' -f 'Folder', 'Size', 'Pruned by'
  foreach ($r in $rows) { Row $r.name $r.bytes $r.by }
  if (-not $Repos) {
    $drive = Get-PSDrive C
    '{0,-34} {1,8} GB free of {2} GB' -f 'C:', [math]::Round($drive.Free / 1GB), [math]::Round(($drive.Free + $drive.Used) / 1GB)
  }
  $pSum = 0; $hSum = 0
  foreach ($r in $rows) { if ($r.p) { $pSum += $r.bytes }; if ($r.h) { $hSum += $r.bytes } }
  # -Hard removes the whole target/, the incremental cache inside it.
  # Not $hard: PowerShell names ignore case, that would be the switch.
  $hardNote = if ((GB $hSum) -ne (GB $pSum)) { ' (with -Hard about {0} GB)' -f (GB $hSum) } else { '' }
  'prune would free about {0} GB{1}' -f (GB $pSum), $hardNote
  if ($spare -and $cargo) { 'prune would leave the cargo registry: a pass is working in {0}' -f ($working -join ', ') }
  ''
}

'Branches and worktrees (merged = into the default branch)'
foreach ($r in $notRepo) { '{0}: not a git repository' -f $r }
foreach ($s in $states) { Show-RepoState $s }

if (-not $Prune) { exit 0 }
''
'Pruning...'
$safe = @()
if (-not $Repos) { foreach ($b in $builds) { $safe += "$b\target\debug\incremental" } }
if ($cargo) {
  if ($spare) { '  left the cargo registry: a pass is working in {0}' -f ($working -join ', ') }
  else { $safe += "$cargo\registry\cache", "$cargo\registry\src", "$cargo\git\checkouts" }
}
foreach ($p in $safe) {
  if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force; "  removed $p" }
}
if (-not $Repos -and $Hard) {
  foreach ($b in $builds) {
    if (Test-Path -LiteralPath "$b\target") { Remove-Item -LiteralPath "$b\target" -Recurse -Force; "  removed $b\target (next build is a full one)" }
  }
}

# Never a remote branch, never a push, never the default branch or a checked-out one, never -D
# or --force: git itself refuses what is not merged or not clean.
$went = @{ branches = 0; worktrees = 0; stale = 0 }
$left = [ordered]@{}
function Leave([string]$what, [string]$why) { "  left {0}: {1}" -f $what, $why; $left[$why] = 1 + [int]$left[$why] }
foreach ($s in $states) {
  if (-not $s.default) { continue }
  if (@($s.stale).Count) {
    [void](GitOut $s.repo @('worktree', 'prune'))
    if ($script:gitCode -eq 0) { $went.stale += @($s.stale).Count; "  pruned {0} stale worktree entries of {1}" -f @($s.stale).Count, $s.name }
  }
  $freed = @()
  foreach ($w in $s.worktrees) {
    $label = "worktree $($w.path)"
    $because = LeftReason $w
    if ($because) { Leave $label $because; continue }
    $out = GitOut $s.repo @('worktree', 'remove', $w.path)
    if ($script:gitCode -eq 0) { $went.worktrees++; "  removed $label"; $freed += $w.branch }
    else { Leave $label ('git refused: ' + (@($out) -join ' ').Trim()) }
  }
  $candidates = @($s.branches) + @($freed | ForEach-Object { [pscustomobject]@{ name = $_; merged = $true; atTip = $false } })
  foreach ($b in $candidates) {
    $label = "branch $($b.name) of $($s.name)"
    if (-not $b.merged) { Leave $label 'not merged'; continue }
    if ($b.atTip) { Leave $label 'no commit of its own yet'; continue }
    $out = GitOut $s.repo @('branch', '-d', $b.name)
    if ($script:gitCode -eq 0) { $went.branches++; "  deleted $label" }
    else { Leave $label ('git refused: ' + (@($out) -join ' ').Trim()) }
  }
}
$leftCount = 0; foreach ($k in $left.Keys) { $leftCount += $left[$k] }
$why = if ($leftCount) { ' (' + ((@($left.Keys | ForEach-Object { '{0} {1}' -f $left[$_], $_ })) -join ', ') + ')' } else { '' }
'branches and worktrees: {0} branches deleted, {1} worktrees removed, {2} stale entries pruned, {3} left{4}' -f $went.branches, $went.worktrees, $went.stale, $leftCount, $why
if (-not $Repos) {
  ''
  '{0,-34} {1,8} GB free' -f 'C: after', [math]::Round((Get-PSDrive C).Free / 1GB)
}
exit 0
