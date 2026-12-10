<#
.SYNOPSIS
    The lists' walk checked by the gate: the four copies of walk_sample.ps1, each copy's own lint run on it,
    the finding each names; written under target/ only, the real lists never changed.

.DESCRIPTION
    Runs, in their own processes:
      1. claude-code/lists/walk_sample.ps1 twice: the same files and bytes at both runs, its last line the folder
      2. each copy's own lint, from the repository's root, as the walk types it:
           powershell -NoProfile -ExecutionPolicy Bypass -File target/lists-walk/<copy>/claude-code/lists/check-settings.ps1
         green/      exit 0, one line "settings: <n> checks green"
         not-json/   exit 1, one line "settings: not valid JSON: ..."
         one-shell/  exit 1, the one line "ask: Bash(node *) has no twin PowerShell(node *)"
         wide-rule/  exit 1, the line "allow: Bash(npm run *) opens cargo or npm whole: move it to ask or narrow it"
                     and one "everyday: wanted ask, got allow: Bash <call>" for each call of the copy's
                     everyday list a Bash rule `npm run *` lets through and the list wants asked
         each broken copy with no other finding: the lines expected are read off the copy's own lists, never
         a count, so the cases hold on any clone's lists as on these
      3. walk_sample.ps1 copied into a made-up repository under target/lists-test/, its folder made a junction to
         another, then its target/ made a junction to another: refused each time, nothing removed or written
         through it; the junctions removed as links, never followed
      4. a copy of what the lint reads made a git repository under target/lists-test/tracked/ (git init, git add):
         local/README.md and local/logs/.gitkeep in its index, its own lint green; local/settings.own.json added,
         the lint red with the one line naming it; taken out of the index (update-index), green again
    Ends on `lists walk: ALL GREEN (<n> cases)`, or the cases that failed and exit 1. Leaves target/lists-walk/
    in place (the walk's sample); removes target/lists-test/ at the end.

.NOTES
    Windows PowerShell 5.1. The source stays ASCII.
#>
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\hooks\repo_root.ps1')
# The script sits in claude-code/lists/: the repository is two levels up.
$repo = Split-Path -Parent (Split-Path -Parent (Resolve-RealPath $PSScriptRoot))
$walk = Join-Path $repo 'target\lists-walk'
$box = Join-Path $repo 'target\lists-test'
$utf8 = New-Object System.Text.UTF8Encoding $false

$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok) {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: ' + $name) }
}
function Run([string] $script) {
    $ErrorActionPreference = 'Continue'
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
function Last($r) { if ($r.lines.Count) { return $r.lines[$r.lines.Count - 1] } else { return '' } }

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
# target/lists-test/ removed, a junction in it as a link; refused when it is itself a link or leads elsewhere.
function Remove-Box {
    if (-not (Test-Path -LiteralPath $box)) { return }
    $item = Get-Item -LiteralPath $box -Force
    if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or (Resolve-RealPath $box) -ne $box) {
        Write-Output ('refused: {0} is not this script''s own folder; nothing removed' -f $box)
        exit 1
    }
    Remove-Tree $box
    [IO.Directory]::Delete($box, $false)
}

# Every file of a folder: its path and its bytes' hash; a junction by its target.
function Snapshot([string] $dir) {
    if (-not (Test-Path -LiteralPath $dir)) { return 'absent' }
    $sha = [Security.Cryptography.SHA256]::Create()
    $lines = New-Object System.Collections.ArrayList
    $stack = New-Object System.Collections.Stack
    $stack.Push($dir)
    while ($stack.Count) {
        $d = $stack.Pop()
        foreach ($e in @(Get-ChildItem -LiteralPath $d -Force)) {
            $rel = $e.FullName.Substring($dir.Length)
            if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) { [void] $lines.Add($rel + ' -> link') }
            elseif ($e.PSIsContainer) { [void] $lines.Add($rel + '\'); $stack.Push($e.FullName) }
            else { [void] $lines.Add($rel + ' ' + [Convert]::ToBase64String($sha.ComputeHash([IO.File]::ReadAllBytes($e.FullName)))) }
        }
    }
    return (@($lines | Sort-Object) -join "`n")
}

# -- 1. the sample, the same at two runs ------------------------------------------------------------------------
$sample = Join-Path $repo 'claude-code\lists\walk_sample.ps1'
$r1 = Run $sample
$snap1 = Snapshot $walk
$r2 = Run $sample
$snap2 = Snapshot $walk
Case 'the sample: made, exit 0 at both runs' ($r1.code -eq 0 -and $r2.code -eq 0)
if ($r2.code -ne 0) { $r2.lines | ForEach-Object { '    ' + $_ } }
Case 'the sample: the same files and bytes at two runs' ($snap1 -ne 'absent' -and $snap1 -eq $snap2)
Case 'the sample: its last line is the folder' ((Last $r2) -eq $walk)
$names = @('green', 'not-json', 'one-shell', 'wide-rule')
Case 'the sample: the four copies' (@($names | Where-Object { Test-Path -LiteralPath (Join-Path $walk ($_ + '\claude-code\lists\check-settings.ps1')) }).Count -eq $names.Count)
$real = [IO.File]::ReadAllText((Join-Path $repo 'claude-code\lists\settings.user.json'))
$green = [IO.File]::ReadAllText((Join-Path $walk 'green\claude-code\lists\settings.user.json'))
Case 'the sample: the green copy holds the lists as they are' ($green -ceq $real)

# -- 2. each copy's own lint, as the walk types it, from the repository's root ------------------------------------
$lints = [ordered]@{}
Push-Location -LiteralPath $repo
try {
    foreach ($n in $names) {
        $rel = 'target/lists-walk/' + $n + '/claude-code/lists/check-settings.ps1'
        $lints[$n] = Run $rel
        foreach ($l in $lints[$n].lines) { Write-Output ('  {0}: {1}' -f $n, $l) }
        Write-Output ('  {0}: exit {1}' -f $n, $lints[$n].code)
    }
}
finally { Pop-Location }

function Same([string[]] $got, [string[]] $want) {
    return ((@($got | Sort-Object) -join "`n") -ceq (@($want | Sort-Object) -join "`n"))
}

$g = $lints['green']
Case 'green: exit 0' ($g.code -eq 0)
Case 'green: one line, the checks green' ($g.lines.Count -eq 1 -and $g.lines[0] -match '^settings: \d+ checks green')

$j = $lints['not-json']
Case 'not-json: exit 1' ($j.code -eq 1)
Case 'not-json: one line, not valid JSON, nothing else red' ($j.lines.Count -eq 1 -and $j.lines[0].StartsWith('settings: not valid JSON: '))

# The rule taken out and its twin, read off the green copy's lists.
$s = $green | ConvertFrom-Json
Case 'one-shell: the lists hold the two rules' (@($s.permissions.ask) -contains 'Bash(node *)' -and @($s.permissions.ask) -contains 'PowerShell(node *)')
$o = $lints['one-shell']
Case 'one-shell: exit 1' ($o.code -eq 1)
Case 'one-shell: the rule left alone named, nothing else red' (Same $o.lines @('ask: Bash(node *) has no twin PowerShell(node *)'))

# The calls of the copy's everyday list a Bash rule `npm run *` lets through and the list wants asked.
$want = @('allow: Bash(npm run *) opens cargo or npm whole: move it to ask or narrow it')
foreach ($line in [IO.File]::ReadAllLines((Join-Path $walk 'wide-rule\claude-code\lists\everyday_calls.txt'))) {
    if (-not $line.Trim() -or $line.TrimStart().StartsWith('#')) { continue }
    $f = $line -split ' \| ', 4
    if ($f.Count -ne 4) { continue }
    $call = $f[3].Trim()
    if ($f[0].Trim() -eq 'ask' -and $f[1].Trim() -eq 'Bash' -and $call -match '^npm run( [^|;&<>]*)?$') { $want += ('everyday: wanted ask, got allow: Bash ' + $call) }
}
$w = $lints['wide-rule']
Case 'wide-rule: exit 1' ($w.code -eq 1)
Case 'wide-rule: an everyday call it moves is in the list' ($want.Count -ge 2)
Case 'wide-rule: the wide rule and each call it moves named, nothing else red' (Same $w.lines $want)
if (-not (Same $w.lines $want)) { $want | ForEach-Object { '    wanted: ' + $_ } }

# -- 3. a folder not its own: refused, nothing removed or written through it --------------------------------------
Remove-Box
$fake = Join-Path $box 'repo'
[void] [IO.Directory]::CreateDirectory((Join-Path $fake 'claude-code\lists'))
[void] [IO.Directory]::CreateDirectory((Join-Path $fake 'claude-code\hooks'))
Copy-Item -LiteralPath $sample -Destination (Join-Path $fake 'claude-code\lists\walk_sample.ps1')
Copy-Item -LiteralPath (Join-Path $repo 'claude-code\hooks\repo_root.ps1') -Destination (Join-Path $fake 'claude-code\hooks\repo_root.ps1')
$fakeSample = Join-Path $fake 'claude-code\lists\walk_sample.ps1'

# Its folder a junction to another.
$elsewhere = Join-Path $box 'elsewhere'
[void] [IO.Directory]::CreateDirectory($elsewhere)
[IO.File]::WriteAllText((Join-Path $elsewhere 'keep.txt'), "keep`n", $utf8)
[void] [IO.Directory]::CreateDirectory((Join-Path $fake 'target'))
New-Item -ItemType Junction -Path (Join-Path $fake 'target\lists-walk') -Target $elsewhere | Out-Null
$r = Run $fakeSample
foreach ($l in $r.lines) { Write-Output ('  its folder a junction: {0}' -f $l) }
Case 'its folder a junction: refused, exit 1' ($r.code -eq 1 -and (Last $r).StartsWith('refused: '))
Case 'its folder a junction: nothing removed through it' ((Test-Path -LiteralPath (Join-Path $elsewhere 'keep.txt')) -and @(Get-ChildItem -LiteralPath $elsewhere -Force).Count -eq 1)
[IO.Directory]::Delete((Join-Path $fake 'target\lists-walk'), $false)
[IO.Directory]::Delete((Join-Path $fake 'target'), $false)

# Its target/ a junction to another, with a lists-walk there, then without.
$other = Join-Path $box 'other'
[void] [IO.Directory]::CreateDirectory((Join-Path $other 'lists-walk'))
[IO.File]::WriteAllText((Join-Path $other 'lists-walk\keep.txt'), "keep`n", $utf8)
New-Item -ItemType Junction -Path (Join-Path $fake 'target') -Target $other | Out-Null
$r = Run $fakeSample
foreach ($l in $r.lines) { Write-Output ('  its target a junction: {0}' -f $l) }
Case 'its target a junction: refused, exit 1' ($r.code -eq 1 -and (Last $r).StartsWith('refused: '))
Case 'its target a junction: nothing removed through it' ((Test-Path -LiteralPath (Join-Path $other 'lists-walk\keep.txt')) -and @(Get-ChildItem -LiteralPath (Join-Path $other 'lists-walk') -Force).Count -eq 1)
[IO.File]::Delete((Join-Path $other 'lists-walk\keep.txt'))
[IO.Directory]::Delete((Join-Path $other 'lists-walk'), $false)
$r = Run $fakeSample
foreach ($l in $r.lines) { Write-Output ('  its target a junction, no folder there: {0}' -f $l) }
Case 'its target a junction, no folder there: refused, exit 1' ($r.code -eq 1 -and (Last $r).StartsWith('refused: '))
Case 'its target a junction, no folder there: nothing written through it' (@(Get-ChildItem -LiteralPath $other -Force).Count -eq 0)
[IO.Directory]::Delete((Join-Path $fake 'target'), $false)
Remove-Box

# -- 4. nothing of local/ tracked but its README and the logs' placeholder (C-4.16) --------------------------------
# A copy of what the lint reads made a repository of its own under target/lists-test/: its README and placeholder
# tracked, the lint green; then an own file added to the index, the lint red naming it, nothing else red.
$tracked = Join-Path $box 'tracked'
foreach ($d in 'claude-code', 'start', 'method', 'page') {
    if (-not (Test-Path -LiteralPath (Join-Path $repo $d))) { continue }
    [void] [IO.Directory]::CreateDirectory($tracked)
    Copy-Item -LiteralPath (Join-Path $repo $d) -Destination (Join-Path $tracked $d) -Recurse -Force
}
Copy-Item -LiteralPath (Join-Path $repo 'status.yaml') -Destination (Join-Path $tracked 'status.yaml')
[void] [IO.Directory]::CreateDirectory((Join-Path $tracked 'local\logs'))
[IO.File]::WriteAllText((Join-Path $tracked 'local\README.md'), "# local`n", $utf8)
[IO.File]::WriteAllText((Join-Path $tracked 'local\logs\.gitkeep'), '', $utf8)
function Invoke-Git([string[]] $GitArgs) {
    $ErrorActionPreference = 'Continue'
    $null = & git.exe -C $tracked @GitArgs 2>$null
    return $LASTEXITCODE
}
$gitOk = (Invoke-Git @('init', '-q')) -eq 0
$gitOk = $gitOk -and (Invoke-Git @('add', '--', 'local/README.md', 'local/logs/.gitkeep')) -eq 0
Case 'tracked: the copy made a repository, its README and placeholder in the index' $gitOk
$lintTracked = Join-Path $tracked 'claude-code\lists\check-settings.ps1'
$r = Run $lintTracked
Case 'tracked: the README and the placeholder alone: the lint green' ($r.code -eq 0 -and $r.lines.Count -eq 1 -and $r.lines[0] -match '^settings: \d+ checks green')
[IO.File]::WriteAllText((Join-Path $tracked 'local\settings.own.json'), '{ "permissions": { "allow": [] } }', $utf8)
$gitOk = (Invoke-Git @('add', '--', 'local/settings.own.json')) -eq 0
$r = Run $lintTracked
foreach ($l in $r.lines) { Write-Output ('  an own file tracked: {0}' -f $l) }
Case 'tracked: an own file in the index: the lint red, the file named, nothing else red' ($gitOk -and $r.code -eq 1 -and $r.lines.Count -eq 1 -and $r.lines[0].StartsWith('local: git tracks local/settings.own.json; '))
$null = Invoke-Git @('update-index', '--force-remove', '--', 'local/settings.own.json')
$r = Run $lintTracked
Case 'tracked: out of the index again: the lint green' ($r.code -eq 0 -and $r.lines.Count -eq 1)
Remove-Box

if ($script:failed.Count) {
    Write-Output ('lists walk: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('lists walk: ALL GREEN ({0} cases)' -f $script:cases)
exit 0
