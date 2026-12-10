<#
.SYNOPSIS
    Makes target/lists-walk/ under the repository it sits in: four copies of what the lint reads, for the
    lists' by-hand walk, so a walk never changes the real lists; the same at each run.

.DESCRIPTION
    What an earlier run left in target/lists-walk/ is removed first, and nothing else, ever: the folder's real
    path must be that folder under the repository's target/ (no junction on the way leading elsewhere), and a
    junction inside it is removed as a link, never followed. Then it writes four copies, each holding what the
    lint reads around it (claude-code with its skills, hooks, install and lists; start, method, page,
    status.yaml, an empty local/ and an empty .git/), copied from this repository:
      green/      the lists as they are
      not-json/   claude-code/lists/settings.user.json with a comma right after its first {
      one-shell/  the ask rule PowerShell(node *) taken out, its Bash twin left alone
      wide-rule/  Bash(npm run *) added at the start of the permissions' allow list
    The walk runs each copy's own lint from the repository's root, one command a copy:
      powershell -NoProfile -ExecutionPolicy Bypass -File target/lists-walk/<copy>/claude-code/lists/check-settings.ps1
    A change that finds nothing to change (the rule absent, no allow list) refuses: exit 1, the copies left as
    they are. Its last line is the folder's path.

.NOTES
    Windows PowerShell 5.1. Writes under target/lists-walk/ only. The source stays ASCII.
#>
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\hooks\repo_root.ps1')
# The script sits in claude-code/lists/: the repository is two levels up.
$repo = Split-Path -Parent (Split-Path -Parent (Resolve-RealPath $PSScriptRoot))
$walk = Join-Path $repo 'target\lists-walk'

# A folder's entries removed, each junction or link as a link, never through it.
function Remove-Tree([string] $Dir) {
    foreach ($e in @(Get-ChildItem -LiteralPath $Dir -Force)) {
        if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            if ($e.PSIsContainer) { [IO.Directory]::Delete($e.FullName, $false) } else { [IO.File]::Delete($e.FullName) }
        }
        elseif ($e.PSIsContainer) { Remove-Tree $e.FullName; [IO.Directory]::Delete($e.FullName, $false) }
        else { $e.Attributes = 'Normal'; [IO.File]::Delete($e.FullName) }
    }
}

if (Test-Path -LiteralPath $walk) {
    $real = Resolve-RealPath $walk
    $item = Get-Item -LiteralPath $walk -Force
    if ($real -ne $walk -or -not $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        Write-Output ('refused: {0} is not this script''s own folder (it leads to {1}); nothing removed' -f $walk, $real)
        exit 1
    }
    Remove-Tree $walk
}
else {
    $realTarget = Resolve-RealPath (Join-Path $repo 'target')
    if ((Test-Path -LiteralPath (Join-Path $repo 'target')) -and $realTarget -ne (Join-Path $repo 'target')) {
        Write-Output ('refused: {0} leads to {1}, not under this repository; nothing written' -f (Join-Path $repo 'target'), $realTarget)
        exit 1
    }
}

# One copy: what the lint reads (its own scripts, the hooks, the table, every script an allow rule names).
function Copy-Lists([string] $dest) {
    foreach ($d in 'claude-code', 'start', 'method', 'page') {
        $from = Join-Path $repo $d
        if (-not (Test-Path -LiteralPath $from)) { continue }
        [void] [IO.Directory]::CreateDirectory((Split-Path -Parent (Join-Path $dest $d)))
        Copy-Item -LiteralPath $from -Destination (Join-Path $dest $d) -Recurse -Force
    }
    Copy-Item -LiteralPath (Join-Path $repo 'status.yaml') -Destination (Join-Path $dest 'status.yaml')
    [void] [IO.Directory]::CreateDirectory((Join-Path $dest 'local'))
    [void] [IO.Directory]::CreateDirectory((Join-Path $dest '.git'))
}

$utf8 = New-Object System.Text.UTF8Encoding $false
$source = [IO.File]::ReadAllText((Join-Path $repo 'claude-code\lists\settings.user.json'))

# The three broken files, each from the lists as they are, one thing wrong.
$brace = $source.IndexOf('{')
if ($brace -lt 0) { Write-Output 'refused: claude-code/lists/settings.user.json holds no {; nothing written'; exit 1 }
$notJson = $source.Substring(0, $brace + 1) + ',' + $source.Substring($brace + 1)

# The rule and the comma after it (the source packs several rules on a line), or the comma before it when last.
$after = '"PowerShell\(node \*\)",[ \t]*'
$before = ',\s*"PowerShell\(node \*\)"'
if ([regex]::Matches($source, $after).Count -eq 1) { $oneShell = [regex]::Replace($source, $after, '') }
elseif ([regex]::Matches($source, $before).Count -eq 1) { $oneShell = [regex]::Replace($source, $before, '') }
else { Write-Output 'refused: the ask rule PowerShell(node *) is not once in claude-code/lists/settings.user.json; nothing written'; exit 1 }

# The permissions' allow list, not the auto mode's: the first "allow": [ after "permissions": {.
$perm = [regex]::Match($source, '"permissions"\s*:\s*\{')
$open = $null
if ($perm.Success) { $open = [regex]::new('"allow"\s*:\s*\[').Match($source, $perm.Index) }
if (-not $open -or -not $open.Success) { Write-Output 'refused: claude-code/lists/settings.user.json has no permissions allow list; nothing written'; exit 1 }
$at = $open.Index + $open.Length
$wideRule = $source.Substring(0, $at) + ' "Bash(npm run *)",' + $source.Substring($at)

$copies = [ordered]@{ 'green' = $source; 'not-json' = $notJson; 'one-shell' = $oneShell; 'wide-rule' = $wideRule }
foreach ($name in $copies.Keys) {
    $dest = Join-Path $walk $name
    Copy-Lists $dest
    # The green copy keeps the file as copied, to the byte.
    if ($name -ne 'green') { [IO.File]::WriteAllText((Join-Path $dest 'claude-code\lists\settings.user.json'), $copies[$name], $utf8) }
}
Write-Output $walk
exit 0
