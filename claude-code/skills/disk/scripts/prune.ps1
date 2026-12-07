<#
.SYNOPSIS
    The disk keeper's remover: the report of disk.ps1 first, then the prune of what it marks safe
    (everything it removes is rebuilt or re-downloaded on demand), each thing removed printed.

.DESCRIPTION
    The lists ask for this script at every run, on both shells, and no allow rule names it; the asks hook
    never remembers a yes to it: each run is the owner's word. The skill pre-approves the report only.
    It dot-sources disk.ps1 beside it for the report (the same tables, the same repositories, the same
    two ways in, refused the same way before anything is measured), then removes:
      prune.ps1           the safe folders (the code folder's incremental cache, the cargo registry and git
                          checkouts unless a pass is working), the merged branches (git branch -d, the safe
                          delete), the clean worktrees of a merged branch (their target/ goes with them), the
                          stale worktree entries
      prune.ps1 -Hard     also every listed repository's target/ (a full rebuild); -Hard changes nothing for
                          the branches and worktrees
      prune.ps1 -Repos <folder>,<folder> -CargoHome <folder>   disk.ps1's ways in for the tests: a default
                          folder or one under target\disk-test only
    Never a remote branch, never a push, never the default branch or a checked-out one, never -D or
    --force: git itself refuses what is not merged or not clean. Never node_modules, ~/.rustup, ~/.cargo/bin.
#>
param([switch]$Hard, [string[]]$Repos, [string]$CargoHome)
$pruneHard = [bool]$Hard
$diskReport = Join-Path $PSScriptRoot 'disk.ps1'
if (-not (Test-Path -LiteralPath $diskReport)) { 'prune: disk.ps1 not found beside this script; nothing removed'; exit 1 }
# The report, in this scope: its tables ($states, $builds, $cargo, $spare, $working) are what is pruned. It raises
# $diskReportDone at its very end only: a way in refused, or any stop before that line, and nothing is removed.
$diskReportDone = $false
. $diskReport -Repos $Repos -CargoHome $CargoHome
$ErrorActionPreference = 'SilentlyContinue'
if ($diskReportDone -ne $true) { 'prune: the report did not reach its end; nothing removed'; exit 1 }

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
if (-not $Repos -and $pruneHard) {
  foreach ($b in $builds) {
    if (Test-Path -LiteralPath "$b\target") { Remove-Item -LiteralPath "$b\target" -Recurse -Force; "  removed $b\target (next build is a full one)" }
  }
}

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
