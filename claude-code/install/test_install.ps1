<#
.SYNOPSIS
    The install's cases, written under target/install-test/ only: the install run from this repository and
    from a copy of it in a folder whose name holds a space, each into a made-up user folder (-To), never
    into ~/.claude.

.DESCRIPTION
    Copies what the install reads and its rules name (claude-code/: the skills, install/, lists/, hooks/; start/, method/, page/,
    status.yaml, an empty local/ and an empty .git/) to target/install-test/another folder/method, then runs, in their own processes:
      1. this repository's install -To target/install-test/home a
      2. the copy's install -To target/install-test/home b
      3. the copy's install with its lists broken (a comma after the first brace) -To target/install-test/home c
      4. twice from a second copy, target/install-test/twins/method, -To target/install-test/home-d (no space, so a plain rule and its quoted twin stay two texts): its lists
         with one rule of a skill's script cut, first the user skills folder's twin, then the repository's; then
         twice more, its lists' data folders value cut, then naming a folder no deny list names
      5. this repository's install into made-up user folders that are someone else's: their own settings with
         no yes, with -Replace, then a second and a third run (home e); a command of their own and pointers of
         ours under the skills' names (home f); a folder of their own under a skill's name (home g); a failure
         forced after the first write, after some, after the last (-FailAfter), and in an empty folder (home h,
         home h2); the preview (home i); a file an earlier install wrote (home j); each compared to the byte
      5b. the owner's own rules, local/settings.own.json of the second copy (home-o, home-p): none, one line and the
         lists alone to the byte; an own file previewed, installed, refused by the lint as his, not parsing; his
         push repositories leaving the clone out and a deny rule of his on an everyday call, installed (the everyday
         calls judged on the lists alone), then a rule cut from the lists themselves, red on the call it flips;
         -Adopt from someone's settings, previewed, run, run again, then installed once mended; a skill of his own
         under the user skills folder, its script there, then not (home-q); a data folder of his named nowhere,
         then in a sentence of his auto mode; an open folder of his inside it, then in no data folder; an open
         folder adopted from someone's settings, previewed, run, then previewed by the install (home-s); his sentences adopted, again, then installed (home-r); the walk's sample
         adopted into the file -Own names and installed with it. Run from this repository, every install is given
         an own file that is never there (-Own), so a clone's own rules never change a case
      6. add-to-project.ps1 on projects start/new-project.ps1 makes (project k, l, m): the files written and
         wired, a second run keeping each, a CLAUDE.md of the project's own kept, the preview; a folder that is
         no project refused
    and checks: each install's lint is green and the settings it writes name its own folder (the hooks'
    commands, the push repositories, the install's ask rules, the Edit rules in their three spellings, a
    skill's script in the repository and in the user folder), in quotes in a shell text when the folder
    holds a space, with no placeholder left and no other repository's folder; its five junctions point to
    its own skill folders; the broken lists install nothing; a rule cut from either folder makes the lint name
    the rule left alone and its missing twin, and nothing is installed; so does a data folders value cut, or
    naming a folder the deny lists do not. The junctions are removed alone first, never
    through them. Ends on `install: ALL GREEN (<n> cases)`, or the cases that failed and exit 1.

.PARAMETER Keep
    Leaves target/install-test/ in place at the end (the two user folders, their junctions, the copy), to
    read what was written; the next run removes it, the junctions alone first.

.NOTES
    Windows PowerShell 5.1.
#>
param([switch] $Keep)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\hooks\repo_root.ps1')
# The script sits in claude-code/install/: the repository is two levels up.
$repo = Split-Path -Parent (Split-Path -Parent (Resolve-RealPath $PSScriptRoot))
$base = Join-Path $repo 'target\install-test'
# The skills the install makes user-level, read as it reads them: the folders holding a SKILL.md and a CONTRACT.md.
$names = @(Get-ChildItem -LiteralPath (Join-Path $repo 'claude-code\skills') -Directory | Where-Object { (Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md')) -and (Test-Path -LiteralPath (Join-Path $_.FullName 'CONTRACT.md')) } | ForEach-Object { $_.Name.ToLowerInvariant() } | Sort-Object)

# A junction a run left behind goes alone first, never through it; then the folder.
function Remove-Box {
    if (-not (Test-Path -LiteralPath $base)) { return }
    foreach ($home_ in @(Get-ChildItem -LiteralPath $base -Directory -Filter 'home*')) {
        foreach ($n in $names) {
            $l = Get-Item -LiteralPath (Join-Path $home_.FullName ('skills\' + $n)) -Force -ErrorAction SilentlyContinue
            if ($l -and ($l.Attributes -band [IO.FileAttributes]::ReparsePoint)) { [IO.Directory]::Delete($l.FullName, $false) }
        }
    }
    Remove-Item -LiteralPath $base -Recurse -Force
}
Remove-Box
function Copy-Repo([string] $dest) {
    foreach ($d in 'claude-code', 'start', 'method', 'page') {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent (Join-Path $dest $d)) | Out-Null
        Copy-Item -LiteralPath (Join-Path $repo $d) -Destination (Join-Path $dest $d) -Recurse -Force
    }
    Copy-Item -LiteralPath (Join-Path $repo 'status.yaml') -Destination (Join-Path $dest 'status.yaml')
    New-Item -ItemType Directory -Force -Path (Join-Path $dest 'local'), (Join-Path $dest '.git') | Out-Null
}
$copy = Join-Path $base 'another folder\method'
Copy-Repo $copy

$script:cases = 0
$script:failed = @()
function Case([string] $name, [bool] $ok) {
    $script:cases++
    if (-not $ok) { $script:failed += $name; Write-Output ('  FAIL: ' + $name) }
}
function Install([string] $from, [string] $to, [string[]] $more = @()) {
    $ErrorActionPreference = 'Continue'
    # Run from this repository, the install is given an own file that is never there, so the owner's own rules
    # (this clone's local/settings.own.json) never change a case; a copy reads its own empty local/.
    if ($from -eq $repo -and $more -notcontains '-Own') { $more = @($more) + @('-Own', (Join-Path $base 'no-own\settings.own.json')) }
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $from 'claude-code\install\sync-claude.ps1') -To $to @more 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}

# What one install must have written, for the repository $from into the user folder $to.
function Test-Install([string] $label, [string] $from, [string] $to) {
    $r = Install $from $to
    $fwd = $from.Replace('\', '/')
    $skills = (Join-Path $to 'skills').Replace('\', '/')
    $q = $fwd.Contains(' ')
    Case ($label + ': the install exits 0') ($r.code -eq 0)
    if ($r.code -ne 0) { $r.lines | Select-Object -First 12 | ForEach-Object { '    ' + $_ } }
    $green = @($r.lines | Where-Object { $_ -match '^settings: \d+ checks green' })
    Case ($label + ': the lint ran green first') ([bool] $green.Count)
    if ($green.Count) { Write-Output ('  {0}: {1}' -f $label, $green[0]) }
    $file = Join-Path $to 'settings.json'
    if (-not (Test-Path -LiteralPath $file)) { Case ($label + ': settings.json written') $false; return }
    $text = [IO.File]::ReadAllText($file)
    $s = $text | ConvertFrom-Json
    Case ($label + ': no placeholder left') ($text.IndexOf('<METHOD>') -lt 0 -and $text.IndexOf('<USER_SKILLS>') -lt 0)
    $p = if ($q) { '"' + $fwd + '/claude-code/hooks/one_command.ps1"' } else { $fwd + '/claude-code/hooks/one_command.ps1' }
    $cmds = @($s.hooks.PreToolUse | ForEach-Object { $_.hooks } | ForEach-Object { $_.command })
    Case ($label + ': the shell hook''s command names its folder') ($cmds -contains ('powershell -NoProfile -ExecutionPolicy Bypass -File ' + $p))
    $pr = if ($q) { '"' + $fwd + '/claude-code/hooks/guard_reads.ps1"' } else { $fwd + '/claude-code/hooks/guard_reads.ps1' }
    $readHook = @($s.hooks.PreToolUse | Where-Object { $_.matcher -eq 'Read|Grep|Glob' } | ForEach-Object { $_.hooks } | Where-Object { $_.command -eq ('powershell -NoProfile -ExecutionPolicy Bypass -File ' + $pr) -and $_.onFailure -eq 'block' })
    Case ($label + ': the read hook''s command names its folder, before Read, Grep and Glob, blocking on its failure') ($readHook.Count -eq 1)
    $push = [string] $s.env.METHOD_PUSH_REPOS
    Case ($label + ': the push repositories name its folder') ($push -eq $fwd -or $push.StartsWith($fwd + ';'))
    $ask = @($s.permissions.ask)
    $sc = if ($q) { '"' + $fwd + '/claude-code/install/sync-claude.ps1"' } else { $fwd + '/claude-code/install/sync-claude.ps1' }
    Case ($label + ': the install''s ask rule names its folder') ($ask -contains ('PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File ' + $sc + ' *)'))
    $allow = @($s.permissions.allow)
    $bash = '/' + $fwd.Substring(0, 1).ToLowerInvariant() + $fwd.Substring(2)
    $back = $from.Replace('/', '\')
    Case ($label + ': the Edit rules in their two other spellings') (($allow -contains ('Edit(' + $back + '\**)')) -and ($allow -contains ('Edit(' + $bash + '/**)')))
    Case ($label + ': a skill''s script in the repository, quoted') ($allow -contains ('PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File "' + $fwd + '/claude-code/skills/disk/scripts/disk.ps1" *)'))
    Case ($label + ': a skill''s script in the user folder, quoted') ($allow -contains ('PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File "' + $skills + '/disk/scripts/disk.ps1" *)'))
    # Its own folder in every spelling taken out, no folder of the checkout the method once came from is left.
    $rest = $text
    foreach ($form in @($fwd, $back.Replace('\', '\\'), $bash, $skills)) { $rest = [regex]::Replace($rest, [regex]::Escape($form), '', 'IgnoreCase') }
    Case ($label + ': no other folder of an agent''s repository') (-not [regex]::IsMatch($rest, '(?i)[\\/]lorisse(?![A-Za-z0-9_.-])(?!/(scripts|SKILL)\b)[\\/"]'))
    $bad = @()
    foreach ($n in $names) {
        $l = Join-Path $to ('skills\' + $n)
        $want = Join-Path $from ('claude-code\skills\' + $n)
        if (-not (Test-Path -LiteralPath $l) -or (Resolve-RealPath $l) -ne $want) { $bad += $n }
    }
    Case ($label + ': the five junctions point to its own skills' + $(if ($bad.Count) { ' (' + ($bad -join ', ') + ')' } else { '' })) ($names.Count -eq 5 -and $bad.Count -eq 0)
}

Test-Install 'from this repository' $repo (Join-Path $base 'home a')
Test-Install 'from a copy in a folder with a space' (Resolve-RealPath $copy) (Join-Path $base 'home b')

# Broken lists: nothing installed.
$lists = Join-Path $copy 'claude-code\lists\settings.user.json'
$good = [IO.File]::ReadAllText($lists)
[IO.File]::WriteAllText($lists, ('{,' + $good.Substring($good.IndexOf('{') + 1)), (New-Object System.Text.UTF8Encoding $false))
$r = Install $copy (Join-Path $base 'home c')
Case 'broken lists: the install fails' ($r.code -ne 0)
Case 'broken lists: the lint says why' ([bool] (@($r.lines | Where-Object { $_ -match '^settings: not valid JSON' }).Count))
Case 'broken lists: nothing written' (-not (Test-Path -LiteralPath (Join-Path $base 'home c\settings.json')))
[IO.File]::WriteAllText($lists, $good, (New-Object System.Text.UTF8Encoding $false))

# A skill's script named in one folder only: the lint goes red naming the rule left alone, in both directions.
# A copy whose folder holds no space, so a plain rule and its quoted twin stay two texts.
$twins = Join-Path $base 'twins\method'
Copy-Repo $twins
$tLists = Join-Path $twins 'claude-code\lists\settings.user.json'
$tGood = [IO.File]::ReadAllText($tLists)
$tFwd = (Resolve-RealPath $twins).Replace('\', '/')
$tSkills = (Join-Path $base 'home-d\skills').Replace('\', '/')
$twinCases = @(
    @{ label = 'the user skills folder''s twin left out'; cut = '<USER_SKILLS>/disk/scripts/disk.ps1'; alone = ($tFwd + '/claude-code/skills/disk/scripts/disk.ps1'); missing = ($tSkills + '/disk/scripts/disk.ps1') }
    @{ label = 'the repository''s twin left out'; cut = '<METHOD>/claude-code/skills/disk/scripts/disk.ps1'; alone = ($tSkills + '/disk/scripts/disk.ps1'); missing = ($tFwd + '/claude-code/skills/disk/scripts/disk.ps1') }
)
foreach ($c in $twinCases) {
    $rule = 'PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File ' + $c.cut + ' *)'
    # The rule and the comma before it, on one line or on its own (the lists' file has one rule a line).
    $cutText = ',\s*"' + [regex]::Escape($rule) + '"'
    Case ('twins, ' + $c.label + ': the rule is in the source to cut') ([regex]::IsMatch($tGood, $cutText))
    [IO.File]::WriteAllText($tLists, [regex]::Replace($tGood, $cutText, ''), (New-Object System.Text.UTF8Encoding $false))
    $r = Install $twins (Join-Path $base 'home-d')
    $want = 'allow: PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File ' + $c.alone + ' *) has no twin PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File ' + $c.missing + ' *)'
    $hit = @($r.lines | Where-Object { $_.StartsWith($want) })
    if ($hit.Count) { Write-Output ('  twins, {0}: {1}' -f $c.label, $hit[0]) }
    Case ('twins, ' + $c.label + ': the install fails') ($r.code -ne 0)
    Case ('twins, ' + $c.label + ': the lint names the rule left alone') ($hit.Count -eq 1)
    Case ('twins, ' + $c.label + ': nothing written') (-not (Test-Path -LiteralPath (Join-Path $base 'home-d\settings.json')))
}
# The data folders, named once in env.METHOD_DATA_FOLDERS: the value cut, then a folder named there and nowhere in
# the deny lists; each time the lint names it and nothing is installed.
$dataCases = @(
    @{ label = 'the data folders'' value cut'; from = ',\s*"METHOD_DATA_FOLDERS":\s*"[^"]*"'; to = ''; want = 'never: a data folder: env.METHOD_DATA_FOLDERS is absent' }
    @{ label = 'a data folder named in no deny list'; from = '"METHOD_DATA_FOLDERS":\s*"'; to = '"METHOD_DATA_FOLDERS": "C:/x/unnamed-data;'; want = 'never: the data folder C:/x/unnamed-data is not named in deny or hard_deny' }
    @{ label = 'an open folder in no data folder'; from = '"METHOD_DATA_FOLDERS":\s*"[^"]*"'; to = '"METHOD_DATA_FOLDERS": "", "METHOD_DATA_OPEN": "C:/x/loose-open"'; want = 'never: the open folder C:/x/loose-open lies in no data folder' }
)
foreach ($c in $dataCases) {
    [IO.File]::WriteAllText($tLists, [regex]::Replace($tGood, $c.from, $c.to), (New-Object System.Text.UTF8Encoding $false))
    $r = Install $twins (Join-Path $base 'home-d')
    $hit = @($r.lines | Where-Object { $_.StartsWith($c.want) })
    if ($hit.Count) { Write-Output ('  data folders, {0}: {1}' -f $c.label, $hit[0]) }
    Case ('data folders, ' + $c.label + ': the install fails, the lint names it') ($r.code -ne 0 -and $hit.Count -eq 1)
    Case ('data folders, ' + $c.label + ': nothing written') (-not (Test-Path -LiteralPath (Join-Path $base 'home-d\settings.json')))
}
[IO.File]::WriteAllText($tLists, $tGood, (New-Object System.Text.UTF8Encoding $false))

# --- A machine that is someone else's: their settings, their commands, their folders (from this repository) ---
$enc = New-Object System.Text.UTF8Encoding $false
# Every file of a user folder, its bytes' hash, and every junction's target: two equal snapshots, nothing changed.
function Get-Snap([string] $dir, [string] $rel) {
    foreach ($e in @(Get-ChildItem -LiteralPath $dir -Force | Sort-Object Name)) {
        $r = $rel + '\' + $e.Name
        if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) { 'junction ' + $r + ' -> ' + ((@($e.Target)[0]) -replace '^\\\\\?\\', '') }
        elseif ($e.PSIsContainer) { 'dir ' + $r; Get-Snap $e.FullName $r }
        else { 'file ' + $r + ' ' + [Convert]::ToBase64String([Security.Cryptography.SHA256]::Create().ComputeHash([IO.File]::ReadAllBytes($e.FullName))) }
    }
}
function Snapshot([string] $dir) {
    if (-not (Test-Path -LiteralPath $dir)) { return 'absent' }
    return (@(Get-Snap $dir '') -join "`n")
}
function Last($r) { if ($r.lines.Count) { return $r.lines[$r.lines.Count - 1] } else { return '' } }
function Has($r, [string] $start) { return [bool] (@($r.lines | Where-Object { $_.StartsWith($start) }).Count) }
function Show([string] $label, $r, [string] $start) { foreach ($l in @($r.lines | Where-Object { $_.StartsWith($start) })) { Write-Output ('  {0}: {1}' -f $label, $l) } }
$listsData = [string] ([IO.File]::ReadAllText((Join-Path $repo 'claude-code\lists\settings.user.json')) | ConvertFrom-Json).env.METHOD_DATA_FOLDERS
$fwdRepo = $repo.Replace('\', '/')
$theirsJson = @'
{
  "model": "sonnet",
  "theme": "dark",
  "env": { "FOO": "bar", "METHOD_PUSH_REPOS": "C:/elsewhere" },
  "permissions": {
    "allow": [ "Bash(npm test *)", "Read" ],
    "deny": [ "Read(./secret/**)" ]
  },
  "hooks": {
    "PreToolUse": [ { "matcher": "Bash", "hooks": [ { "type": "command", "command": "echo mine" } ] } ]
  }
}
'@
$theirsBytes = $enc.GetBytes($theirsJson)
function Hash([string] $path) { if (-not (Test-Path -LiteralPath $path)) { return 'absent' }; return [Convert]::ToBase64String([Security.Cryptography.SHA256]::Create().ComputeHash([IO.File]::ReadAllBytes($path))) }
$theirsHash = [Convert]::ToBase64String([Security.Cryptography.SHA256]::Create().ComputeHash($theirsBytes))

# Someone's own settings, no yes: nothing written, what was found said.
$homeE = Join-Path $base 'home e'
New-Item -ItemType Directory -Force -Path $homeE | Out-Null
[IO.File]::WriteAllBytes((Join-Path $homeE 'settings.json'), $theirsBytes)
$before = Snapshot $homeE
$r = Install $repo $homeE
Show 'their settings, no yes' $r 'the settings file'
Show 'their settings, no yes' $r '  found:'
Show 'their settings, no yes' $r 'nothing changed'
Case 'their settings, no yes: the install stops' ($r.code -ne 0)
Case 'their settings, no yes: nothing written' ((Snapshot $homeE) -eq $before)
Case 'their settings, no yes: the counts and the other keys said' (Has $r '  found: 3 rules (2 allow, 0 ask, 1 deny), 1 hooks, other keys: model, theme, env')
Case 'their settings, no yes: what it would do said' (Has $r '  would do: keep it as ')
Case 'their settings, no yes: the last line is nothing changed, naming the switch' ((Last $r).StartsWith('nothing changed: ') -and (Last $r).Contains('-Replace'))

# With the yes: the other keys carried, their rules and hooks named, the first copy kept.
$r = Install $repo $homeE @('-Replace')
Show 'their settings, with -Replace' $r 'first copy'
Show 'their settings, with -Replace' $r 'carried'
Show 'their settings, with -Replace' $r '  not carried'
Show 'their settings, with -Replace' $r 'installed'
$sE = $null
try { $sE = [IO.File]::ReadAllText((Join-Path $homeE 'settings.json')) | ConvertFrom-Json } catch { }
Case 'with -Replace: the install exits 0, the last line installed' ($r.code -eq 0 -and (Last $r).StartsWith('installed -> '))
Case 'with -Replace: the file written reads as JSON' ($null -ne $sE)
Case 'with -Replace: the first copy holds the file found, to the byte' ((Hash (Join-Path $homeE 'settings.json.before-method')) -eq $theirsHash)
Case 'with -Replace: their other keys carried as they were' ($sE -and $sE.theme -eq 'dark' -and $sE.model -eq 'sonnet' -and $sE.env.FOO -eq 'bar')
Case 'with -Replace: the install''s own environment values from the lists' ($sE -and ([string] $sE.env.METHOD_PUSH_REPOS).StartsWith($fwdRepo) -and ([string] $sE.env.METHOD_DATA_FOLDERS) -ceq $listsData)
Case 'with -Replace: their rules and hooks not carried' ($sE -and (@($sE.permissions.allow) -notcontains 'Bash(npm test *)') -and -not (@($sE.hooks.PreToolUse | ForEach-Object { $_.hooks } | ForEach-Object { $_.command }) -contains 'echo mine'))
Case 'with -Replace: each rule and hook of theirs named' ((Has $r '  not carried, a rule of its own -> allow: Bash(npm test *)') -and (Has $r '  not carried, a rule of its own -> deny: Read(./secret/**)') -and (Has $r '  not carried, a hook of its own -> PreToolUse (Bash): echo mine') -and -not (Has $r '  not carried, a rule of its own -> allow: Read'))
Case 'with -Replace: the lists'' rules and the five junctions in place' ($sE -and (@($sE.permissions.allow) -contains 'Glob') -and @($names | Where-Object { Test-Path -LiteralPath (Join-Path $homeE ('skills\' + $_)) }).Count -eq $names.Count)

# A second and a third run: the file is the install's own, no question, the first copy the same bytes.
foreach ($run in 'second', 'third') {
    $r = Install $repo $homeE
    $sE = $null
    try { $sE = [IO.File]::ReadAllText((Join-Path $homeE 'settings.json')) | ConvertFrom-Json } catch { }
    Case ('a ' + $run + ' run: installed with no question') ($r.code -eq 0 -and (Last $r).StartsWith('installed -> ') -and -not (Has $r 'the settings file is someone'))
    Case ('a ' + $run + ' run: the first copy the same bytes') ((Hash (Join-Path $homeE 'settings.json.before-method')) -eq $theirsHash)
    Case ('a ' + $run + ' run: their keys still carried') ($sE -and $sE.theme -eq 'dark' -and $sE.model -eq 'sonnet' -and $sE.env.FOO -eq 'bar')
    Case ('a ' + $run + ' run: nothing of the lists'' own named as not carried') (-not (Has $r '  not carried'))
}

# The walk's sample user folder (walk_sample.ps1, from the copy): the same at two runs, holding each thing the
# walk needs; it refuses to remove a folder that is not its own.
function Walk-Sample() {
    $ErrorActionPreference = 'Continue'
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $copy 'claude-code\install\walk_sample.ps1') 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
$walkDir = Join-Path (Resolve-RealPath $copy) 'target\install-walk'
$r1 = Walk-Sample
$snap1 = Snapshot $walkDir
$r2 = Walk-Sample
Case 'the walk''s sample: the same files and bytes at two runs' ($r1.code -eq 0 -and $r2.code -eq 0 -and $snap1 -ne 'absent' -and (Snapshot $walkDir) -eq $snap1)
Case 'the walk''s sample: its last line is the folder' ((Last $r2) -eq $walkDir)
$sw = $null
try { $sw = [IO.File]::ReadAllText((Join-Path $walkDir 'settings.json')) | ConvertFrom-Json } catch { }
Case 'the walk''s sample: settings of their own, each thing there' ($sw -and @($sw.permissions.allow).Count -eq 2 -and @($sw.permissions.deny).Count -eq 1 -and @($sw.hooks.PSObject.Properties).Count -eq 1 -and $sw.model -and $sw.theme -and @($sw.env.PSObject.Properties).Count -eq 1 -and $sw.disableAllHooks -eq $true -and $sw.permissions.defaultMode)
$r = Install $copy $walkDir @('-Preview')
Case 'the walk''s sample: the install finds it someone''s own, with the switch off' ((Has $r 'the settings file is someone''s own') -and (Has $r '  not carried, a key that switches the hooks off -> disableAllHooks: true') -and (Has $r '  not carried, a permissions entry of its own -> defaultMode: '))
Case 'the walk''s sample: a command of their own kept, the pointer of ours removed' ((Has $r ('kept, a command of its own -> ' + (Join-Path $walkDir 'commands\notes.md'))) -and (Has $r ('would remove the old pointer -> ' + (Join-Path $walkDir 'commands\disk.md'))))
# Its folder a junction to another: refused, nothing removed there.
$elsewhere = Join-Path $base 'elsewhere'
New-Item -ItemType Directory -Force -Path $elsewhere | Out-Null
[IO.File]::WriteAllText((Join-Path $elsewhere 'keep.txt'), "keep`n", $enc)
Remove-Item -LiteralPath $walkDir -Recurse -Force
New-Item -ItemType Junction -Path $walkDir -Target $elsewhere | Out-Null
$r = Walk-Sample
Show 'the walk''s sample, not its own' $r 'refused'
Case 'the walk''s sample: a folder not its own refused' ($r.code -ne 0 -and (Last $r).StartsWith('refused: '))
Case 'the walk''s sample: nothing removed through it' ((Test-Path -LiteralPath (Join-Path $elsewhere 'keep.txt')) -and @(Get-ChildItem -LiteralPath $elsewhere -Force).Count -eq 1)
[IO.Directory]::Delete($walkDir, $false)

# A key that switches the hooks off, and the other entries of their permissions: not carried, each named,
# readable in the first copy; the key's false value carried as any key.
$homeK = Join-Path $base 'home k'
New-Item -ItemType Directory -Force -Path $homeK | Out-Null
$offJson = @'
{
  "disableAllHooks": true,
  "theme": "light",
  "permissions": {
    "defaultMode": "plan",
    "additionalDirectories": [ "D:/work/one-folder-of-theirs", "D:/work/another-folder-of-theirs", "D:/work/a-third-folder-of-theirs" ],
    "allow": [ "Read" ]
  }
}
'@
[IO.File]::WriteAllText((Join-Path $homeK 'settings.json'), $offJson, $enc)
$offHash = Hash (Join-Path $homeK 'settings.json')
$r = Install $repo $homeK @('-Preview')
Show 'the layer switched off, preview' $r '  found:'
Show 'the layer switched off, preview' $r '  not carried'
Case 'their permissions entries: the found line names them' (Has $r '  found: 1 rules (1 allow, 0 ask, 0 deny), 0 hooks, other keys: disableAllHooks, theme, other permissions entries: defaultMode, additionalDirectories')
Case 'their permissions entries and the switch: the preview names them' ((Has $r '  not carried, a key that switches the hooks off -> disableAllHooks: true') -and (Has $r '  not carried, a permissions entry of its own -> defaultMode: plan') -and (Has $r '  not carried, a permissions entry of its own -> additionalDirectories: '))
$r = Install $repo $homeK @('-Replace')
$sK = $null
try { $sK = [IO.File]::ReadAllText((Join-Path $homeK 'settings.json')) | ConvertFrom-Json } catch { }
$fK = $null
try { $fK = [IO.File]::ReadAllText((Join-Path $homeK 'settings.json.before-method')) | ConvertFrom-Json } catch { }
$listsMode = ([IO.File]::ReadAllText((Join-Path $repo 'claude-code\lists\settings.user.json')) | ConvertFrom-Json).permissions.defaultMode
$dirsLine = @($r.lines | Where-Object { $_.StartsWith('  not carried, a permissions entry of its own -> additionalDirectories: ') })
Case 'the switch: installed, disableAllHooks not carried' ($r.code -eq 0 -and $sK -and -not ($sK.PSObject.Properties.Name -contains 'disableAllHooks') -and $sK.theme -eq 'light')
Case 'the switch: named with its reason' (Has $r '  not carried, a key that switches the hooks off -> disableAllHooks: true (every hook of the layer would stop running)')
Case 'their permissions entries: not carried' ($sK -and -not ($sK.permissions.PSObject.Properties.Name -contains 'additionalDirectories') -and $sK.permissions.defaultMode -eq $listsMode)
Case 'their permissions entries: each named, a long value shortened' ((Has $r '  not carried, a permissions entry of its own -> defaultMode: plan') -and $dirsLine.Count -eq 1 -and $dirsLine[0].EndsWith('...'))
Case 'the switch and their entries: readable in the first copy' ((Hash (Join-Path $homeK 'settings.json.before-method')) -eq $offHash -and $fK -and $fK.disableAllHooks -eq $true -and @($fK.permissions.additionalDirectories).Count -eq 3 -and (Has $r ('  they stay readable in ' + (Join-Path $homeK 'settings.json.before-method'))))
$homeL = Join-Path $base 'home l'
New-Item -ItemType Directory -Force -Path $homeL | Out-Null
[IO.File]::WriteAllText((Join-Path $homeL 'settings.json'), "{ `"disableAllHooks`": false, `"theme`": `"dark`" }", $enc)
$r = Install $repo $homeL @('-Replace')
$sL = $null
try { $sL = [IO.File]::ReadAllText((Join-Path $homeL 'settings.json')) | ConvertFrom-Json } catch { }
Show 'the switch false' $r 'carried'
Case 'the switch false: carried as any key' ($r.code -eq 0 -and $sL -and $sL.disableAllHooks -eq $false -and (Has $r 'carried -> disableAllHooks, theme'))
Case 'the switch false: no line on it' (-not (Has $r '  not carried, a key that switches the hooks off'))

# A command of the user's own under a skill's name: kept, named; a pointer of ours, by what it holds: removed.
$homeF = Join-Path $base 'home f'
New-Item -ItemType Directory -Force -Path (Join-Path $homeF 'commands') | Out-Null
$ownCmd = Join-Path $homeF 'commands\notes.md'
[IO.File]::WriteAllText($ownCmd, "---`r`ndescription: my notes`r`n---`r`nList my notes.`r`n", $enc)
$ownHash = Hash $ownCmd
$bom = New-Object System.Text.UTF8Encoding $true
[IO.File]::WriteAllText((Join-Path $homeF 'commands\disk.md'), "---`r`ndescription: The disk keeper: what the builds weigh, and prune what is safe`r`n---`r`nRead ``C:\software\method\.claude\commands\disk.md`` and follow it exactly.`r`n", $bom)
[IO.File]::WriteAllText((Join-Path $homeF 'commands\feedback.md'), "---`r`ndescription: Read the feedback notes, from any folder`r`n---`r`nRead ``C:\software\method\.claude\commands\feedback.md`` and follow it exactly. That file is`r`nthe source; this one only points to it so ``/open`` works from every folder on this machine.`r`n", $bom)
[IO.File]::WriteAllText((Join-Path $homeF 'commands\asks.md'), "---`r`ndescription: mine`r`n---`r`nRead ``C:\software\method\.claude\commands\asks.md`` and follow it exactly.`r`nThen also do my own thing.`r`n", $enc)
$r = Install $repo $homeF
Show 'commands' $r 'kept'
Show 'commands' $r 'removed the old pointer'
Case 'a command of its own: the install goes through' ($r.code -eq 0 -and (Last $r).StartsWith('installed -> '))
Case 'a command of its own: kept, the same bytes' ((Hash $ownCmd) -eq $ownHash)
Case 'a command of its own: named in one line' (Has $r ('kept, a command of its own -> ' + $ownCmd))
Case 'a command holding a pointer and more: kept' ((Test-Path -LiteralPath (Join-Path $homeF 'commands\asks.md')) -and (Has $r ('kept, a command of its own -> ' + (Join-Path $homeF 'commands\asks.md'))))
Case 'a pointer of ours: removed, each named' (-not (Test-Path -LiteralPath (Join-Path $homeF 'commands\disk.md')) -and -not (Test-Path -LiteralPath (Join-Path $homeF 'commands\feedback.md')) -and (Has $r ('removed the old pointer -> ' + (Join-Path $homeF 'commands\disk.md'))) -and (Has $r ('removed the old pointer -> ' + (Join-Path $homeF 'commands\feedback.md'))))

# A folder of the user's own under a skill's name: refused before any write.
$homeG = Join-Path $base 'home g'
New-Item -ItemType Directory -Force -Path (Join-Path $homeG 'skills\feedback') | Out-Null
[IO.File]::WriteAllText((Join-Path $homeG 'skills\feedback\SKILL.md'), "mine`n", $enc)
$before = Snapshot $homeG
$r = Install $repo $homeG
Show 'a folder of its own' $r 'refused'
Show 'a folder of its own' $r 'nothing changed'
Case 'a folder of its own under a skill''s name: refused' ($r.code -ne 0 -and (Has $r ('refused -> ' + (Join-Path $homeG 'skills\feedback') + ': a folder of its own under the skill''s name /feedback')))
Case 'a folder of its own under a skill''s name: nothing written' ((Snapshot $homeG) -eq $before)
Case 'a folder of its own under a skill''s name: the last line nothing changed' ((Last $r).StartsWith('nothing changed: '))

# A failure forced after the first write, after some, after the last: everything back, to the byte.
$homeH = Join-Path $base 'home h'
[void] (Install $repo $homeH)
[void] (Install $repo $homeH)
[IO.Directory]::Delete((Join-Path $homeH 'skills\notes'), $false)
New-Item -ItemType Junction -Path (Join-Path $homeH 'skills\notes') -Target (Join-Path (Resolve-RealPath $copy) 'claude-code\skills\notes') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $homeH 'commands') | Out-Null
[IO.File]::WriteAllText((Join-Path $homeH 'commands\asks.md'), "---`r`ndescription: x`r`n---`r`nRead ``C:\software\method\.claude\commands\asks.md`` and follow it exactly.`r`n", $bom)
$before = Snapshot $homeH
foreach ($n in 1, 7, 13) {
    $r = Install $repo $homeH @('-FailAfter', "$n")
    if ($n -eq 1) { Show 'a failure forced' $r 'failed'; Show 'a failure forced' $r 'nothing changed' }
    Case ('a failure after write ' + $n + ': the install fails, the last line nothing changed') ($r.code -ne 0 -and (Last $r).StartsWith('nothing changed: '))
    Case ('a failure after write ' + $n + ': every file and junction back, to the byte') ((Snapshot $homeH) -eq $before)
}
$homeH2 = Join-Path $base 'home h2'
$r = Install $repo $homeH2 @('-FailAfter', '4')
Case 'a failure in an empty user folder: nothing left' ($r.code -ne 0 -and -not (Test-Path -LiteralPath $homeH2))

# The preview: nothing written, each write printed.
$homeI = Join-Path $base 'home i'
New-Item -ItemType Directory -Force -Path (Join-Path $homeI 'commands') | Out-Null
[IO.File]::WriteAllBytes((Join-Path $homeI 'settings.json'), $theirsBytes)
[IO.File]::WriteAllText((Join-Path $homeI 'commands\disk.md'), "---`r`ndescription: d`r`n---`r`nRead ``C:\software\method\.claude\commands\disk.md`` and follow it exactly.`r`n", $bom)
$before = Snapshot $homeI
$r = Install $repo $homeI @('-Preview')
Show 'the preview' $r 'would'
Show 'the preview' $r 'first:'
Show 'the preview' $r 'nothing changed'
Case 'the preview: nothing written' ($r.code -eq 0 -and (Snapshot $homeI) -eq $before)
Case 'the preview: the settings'' writes printed' ((Has $r ('would back up -> ' + (Join-Path $homeI 'settings.json.bak'))) -and (Has $r ('would keep the first copy -> ' + (Join-Path $homeI 'settings.json.before-method'))) -and (Has $r ('would replace -> ' + (Join-Path $homeI 'settings.json'))) -and (Has $r 'would carry -> model, theme, env (FOO)'))
Case 'the preview: each junction and pointer printed' ((@($r.lines | Where-Object { $_.StartsWith('would make the junction -> ') }).Count -eq $names.Count) -and (Has $r ('would create the folder -> ' + (Join-Path $homeI 'skills'))) -and (Has $r ('would remove the old pointer -> ' + (Join-Path $homeI 'commands\disk.md'))))
Case 'the preview: the yes still needed said, the last line nothing changed (preview)' ((Has $r 'first: the settings file is someone''s own') -and (Last $r) -eq 'nothing changed (preview)')

# The owner's case: a file an earlier install wrote (its hooks run method/hooks/one_command.ps1, the place
# before the folders' cut): no question.
$homeJ = Join-Path $base 'home j'
New-Item -ItemType Directory -Force -Path $homeJ | Out-Null
$oldOurs = "{`r`n  `"env`": { `"METHOD_PUSH_REPOS`": `"C:/old/place`", `"METHOD_DATA_FOLDERS`": `"C:/old/data`" },`r`n  `"hooks`": { `"PreToolUse`": [ { `"matcher`": `"Bash|PowerShell`", `"hooks`": [ { `"type`": `"command`", `"command`": `"powershell -NoProfile -ExecutionPolicy Bypass -File C:/software/method/method/hooks/one_command.ps1`", `"timeout`": 10 } ] } ] },`r`n  `"permissions`": { `"allow`": [ `"Bash(ls *)`" ] }`r`n}`r`n"
[IO.File]::WriteAllText((Join-Path $homeJ 'settings.json'), $oldOurs, $enc)
$oldHash = Hash (Join-Path $homeJ 'settings.json')
$r = Install $repo $homeJ
$sJ = $null
try { $sJ = [IO.File]::ReadAllText((Join-Path $homeJ 'settings.json')) | ConvertFrom-Json } catch { }
Case 'a file of ours: installed with no question' ($r.code -eq 0 -and (Last $r).StartsWith('installed -> ') -and -not (Has $r 'the settings file is someone'))
Case 'a file of ours: no first copy, the old one in .bak' (-not (Test-Path -LiteralPath (Join-Path $homeJ 'settings.json.before-method')) -and (Hash (Join-Path $homeJ 'settings.json.bak')) -eq $oldHash)
Case 'a file of ours: the lists'' values in place of the old values' ($sJ -and ([string] $sJ.env.METHOD_PUSH_REPOS).StartsWith($fwdRepo) -and ([string] $sJ.env.METHOD_DATA_FOLDERS) -ceq $listsData)

# --- The owner's own rules: local/settings.own.json of the second copy (under target/), merged before the lint ---
. (Join-Path $repo 'claude-code\lists\placeholder.ps1')
$tRepo = Resolve-RealPath $twins
$ownFile = Join-Path $tRepo 'local\settings.own.json'
$homeO = Join-Path $base 'home-o'
# No own file: one line says so, and the settings written are the lists with their placeholders written, to the byte.
$r = Install $twins $homeO
$alone = Expand-ListsJson ([IO.File]::ReadAllText($tLists)) $tRepo (Join-Path $homeO 'skills')
Show 'own, none' $r 'own:'
Case 'own, none: one line says there is none' (Has $r ('own: none, no file ' + $ownFile))
Case 'own, none: installed, the settings the lists alone to the byte' ($r.code -eq 0 -and (Test-Path -LiteralPath (Join-Path $homeO 'settings.json')) -and [IO.File]::ReadAllText((Join-Path $homeO 'settings.json')) -ceq $alone)
# An own file: rules carried after the lists' own, one never twice, a placeholder written, his values of the
# three names in place of the lists', every key it does not read named and left out.
$walkRule = 'PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File <METHOD>/claude-code/install/walk_sample.ps1 *)'
# His sentences for the auto mode: one the lists hold, one twice, one longer than eighty characters, a key the own file
# does not hold under autoMode.
$longSentence = 'Writing, moving or deleting anything under C:/x/own-data from an agent, whatever the tool or the path it is called by'
$ownJson = @"
{
  "permissions": {
    "allow": [ "Bash(make *)", "Glob", "Bash(make *)", "$walkRule" ],
    "ask": [ "Bash(terraform *)", "PowerShell(terraform *)" ],
    "deny": [ "Read(C:/x/own-data/**)" ],
    "defaultMode": "plan"
  },
  "env": { "OWN_TOOL": "on", "METHOD_PUSH_REPOS": "<METHOD>;C:/x/other-repo", "METHOD_DATA_FOLDERS": "C:/x/own-data" },
  "hooks": { "PreToolUse": [ { "matcher": "Bash", "hooks": [ { "type": "command", "command": "echo his" } ] } ] },
  "autoMode": { "allow": [ "anything at all", "`$defaults" ], "soft_deny": [ "Running make clean in a project of his", "Running make clean in a project of his" ], "hard_deny": [ "$longSentence" ], "environment": [ "his machine" ] },
  "model": "opus"
}
"@
[IO.File]::WriteAllText($ownFile, $ownJson, $enc)
$walkWritten = Expand-ListsLine $walkRule $tRepo (Join-Path $homeO 'skills') -Shell
$before = Snapshot $homeO
$r = Install $twins $homeO @('-Preview')
Show 'own, the preview' $r 'own'
Case 'own, the preview: nothing written' ($r.code -eq 0 -and (Snapshot $homeO) -eq $before)
Case 'own, the preview: each entry carried named' ((Has $r 'own -> allow: Bash(make *)') -and (Has $r 'own -> ask: Bash(terraform *)') -and (Has $r 'own -> ask: PowerShell(terraform *)') -and (Has $r 'own -> deny: Read(C:/x/own-data/**)') -and (Has $r 'own -> env: OWN_TOOL = on') -and (Has $r 'own -> env: METHOD_PUSH_REPOS = ') -and (Has $r 'own -> env: METHOD_DATA_FOLDERS = C:/x/own-data'))
$longLine = @($r.lines | Where-Object { $_.StartsWith('own -> allow: PowerShell(') })
Case 'own, the preview: a long entry cut at eighty characters' ($longLine.Count -eq 1 -and $longLine[0].Length -eq ('own -> '.Length + 80) -and $longLine[0].EndsWith('...'))
Case 'own, the preview: what is left out named with why' ((Has $r 'own, left out -> allow: Glob: the lists hold it already') -and (Has $r 'own, left out -> allow: Bash(make *): twice in the own file, carried once') -and (Has $r 'own, left out -> hooks: ') -and (Has $r 'own, left out -> model: ') -and (Has $r 'own, left out -> permissions.defaultMode: '))
Case 'own, the preview: each sentence of his named with its list' ((Has $r 'own -> autoMode.allow: anything at all') -and (Has $r 'own -> autoMode.soft_deny: Running make clean in a project of his') -and (Has $r 'own -> autoMode.hard_deny: Writing, moving or deleting anything under C:/x/own-data'))
$longSentenceLine = @($r.lines | Where-Object { $_.StartsWith('own -> autoMode.hard_deny: ') })
Case 'own, the preview: a long sentence cut at eighty characters' ($longSentenceLine.Count -eq 1 -and $longSentenceLine[0].Length -eq ('own -> autoMode.hard_deny: '.Length + 80) -and $longSentenceLine[0].EndsWith('...'))
Case 'own, the preview: a sentence the lists hold, one twice, another key of the auto mode named with why' ((Has $r 'own, left out -> autoMode.allow: $defaults: the lists hold it already') -and (Has $r 'own, left out -> autoMode.soft_deny: Running make clean in a project of his: twice in the own file, carried once') -and (Has $r 'own, left out -> autoMode.environment: ') -and -not (Has $r 'own, left out -> autoMode: '))
$r = Install $twins $homeO
$sO = $null
try { $sO = [IO.File]::ReadAllText((Join-Path $homeO 'settings.json')) | ConvertFrom-Json } catch { }
$lO = [IO.File]::ReadAllText($tLists) | ConvertFrom-Json
$allowO = @($sO.permissions.allow)
$nAllow = @($lO.permissions.allow).Count
Case 'own, installed: the lint green on the whole, the last line installed' ($r.code -eq 0 -and (Has $r 'settings: ') -and (Last $r).StartsWith('installed -> '))
Case 'own, installed: his rules after the lists'' own, in his order, one never twice, the placeholder written' ($sO -and $allowO.Count -eq $nAllow + 2 -and $allowO[$nAllow] -ceq 'Bash(make *)' -and $allowO[$nAllow + 1] -ceq $walkWritten -and @($allowO | Where-Object { $_ -ceq 'Glob' }).Count -eq 1)
Case 'own, installed: his ask and deny rules last in their lists' ($sO -and @($sO.permissions.ask)[-2] -ceq 'Bash(terraform *)' -and @($sO.permissions.ask)[-1] -ceq 'PowerShell(terraform *)' -and @($sO.permissions.deny)[-1] -ceq 'Read(C:/x/own-data/**)')
Case 'own, installed: his env values, the three names his in place of the lists''' ($sO -and $sO.env.OWN_TOOL -ceq 'on' -and $sO.env.METHOD_PUSH_REPOS -ceq ($tRepo.Replace('\', '/') + ';C:/x/other-repo') -and $sO.env.METHOD_DATA_FOLDERS -ceq 'C:/x/own-data')
Case 'own, installed: no hook, no other key of his' ($sO -and -not (@($sO.hooks.PreToolUse | ForEach-Object { $_.hooks } | ForEach-Object { $_.command }) -contains 'echo his') -and -not ($sO.PSObject.Properties.Name -contains 'model') -and $sO.permissions.defaultMode -ceq $lO.permissions.defaultMode)
Case 'own, installed: his sentences after the lists'' own in their lists, one never twice, no other key of the auto mode' ($sO -and @($sO.autoMode.allow).Count -eq @($lO.autoMode.allow).Count + 1 -and @($sO.autoMode.allow)[-1] -ceq 'anything at all' -and @($sO.autoMode.soft_deny).Count -eq @($lO.autoMode.soft_deny).Count + 1 -and @($sO.autoMode.soft_deny)[-1] -ceq 'Running make clean in a project of his' -and @($sO.autoMode.hard_deny).Count -eq @($lO.autoMode.hard_deny).Count + 1 -and @($sO.autoMode.hard_deny)[-1] -ceq $longSentence -and -not ($sO.autoMode.PSObject.Properties.Name -contains 'environment'))
# A rule of his the lint refuses: named as his, nothing installed.
$beforeO = Snapshot $homeO
[IO.File]::WriteAllText($ownFile, '{ "permissions": { "allow": [ "Bash(python *)" ] } }', $enc)
$r = Install $twins $homeO
Show 'own, refused by the lint' $r 'allow: Bash(python *)'
Case 'own, a rule the lint refuses: named as his, nothing installed' ($r.code -ne 0 -and (Has $r 'allow: Bash(python *) opens') -and @($r.lines | Where-Object { $_.StartsWith('allow: Bash(python *) opens') -and $_.EndsWith('(a rule of the owner''s own, local/settings.own.json)') }).Count -eq 1 -and (Last $r).StartsWith('nothing changed: ') -and (Snapshot $homeO) -eq $beforeO)
# A file that does not parse: one line naming it, nothing installed.
[IO.File]::WriteAllText($ownFile, '{ "permissions": ', $enc)
$r = Install $twins $homeO
Show 'own, not JSON' $r 'own:'
Case 'own, a file that does not parse: one line naming it, nothing installed' ($r.code -ne 0 -and @($r.lines | Where-Object { $_.StartsWith('own: ' + $ownFile + ' is not valid JSON') }).Count -eq 1 -and (Last $r).StartsWith('nothing changed: ') -and -not (Has $r 'settings: ') -and (Snapshot $homeO) -eq $beforeO)
# His choices against the everyday calls (lists C-4.11): his push repositories leave the clone out, a deny rule of his
# refuses an everyday call. The everyday calls are judged on the lists alone: the lint green, installed, his values written.
$hisDeny = 'PowerShell(cargo check *)'
[IO.File]::WriteAllText($ownFile, ('{ "permissions": { "deny": [ "' + $hisDeny + '" ] }, "env": { "METHOD_PUSH_REPOS": "C:/x/other-repo" } }'), $enc)
$r = Install $twins $homeO
Show 'own, his choices against the everyday calls' $r 'everyday:'
$sH = $null
try { $sH = [IO.File]::ReadAllText((Join-Path $homeO 'settings.json')) | ConvertFrom-Json } catch { }
Case 'own, his push repositories leaving the clone out and a deny rule of his on an everyday call: the lint green, installed, his values written' ($r.code -eq 0 -and -not (Has $r 'everyday:') -and (Has $r 'settings: ') -and (Last $r).StartsWith('installed -> ') -and $sH -and $sH.env.METHOD_PUSH_REPOS -ceq 'C:/x/other-repo' -and @($sH.permissions.deny)[-1] -ceq $hisDeny)
# The regression the everyday list is for, his file given all the same: a rule cut from the lists themselves flips an
# everyday call, red, the call named, nothing installed.
$hashH = Hash (Join-Path $homeO 'settings.json')
$cutBuild = ',\s*"' + [regex]::Escape('Bash(cargo build *)') + '"'
Case 'own, a rule cut from the lists: the rule is in the source to cut' ([regex]::IsMatch($tGood, $cutBuild))
[IO.File]::WriteAllText($tLists, [regex]::Replace($tGood, $cutBuild, ''), $enc)
$r = Install $twins $homeO
Show 'own, a rule cut from the lists' $r 'everyday:'
Case 'own, a rule cut from the lists: the everyday call it flips named, red, nothing installed' ($r.code -ne 0 -and @($r.lines | Where-Object { $_ -ceq 'everyday: wanted allow, got ask: Bash cargo build' }).Count -eq 1 -and (Last $r).StartsWith('nothing changed: ') -and (Hash (Join-Path $homeO 'settings.json')) -eq $hashH)
[IO.File]::WriteAllText($tLists, $tGood, $enc)
Remove-Item -LiteralPath $ownFile -Force

# Adopting what a machine has: someone's own settings; the preview names and writes nothing; the run writes the own
# file and changes no settings; a second run adopts nothing twice; an entry the lint refuses adopted, named so.
$homeP = Join-Path $base 'home-p'
New-Item -ItemType Directory -Force -Path $homeP | Out-Null
$foundP = @"
{
  "env": { "METHOD_PUSH_REPOS": "$($tRepo.Replace('\', '/'));C:/x/pushed-repo", "OTHER": "1" },
  "permissions": {
    "allow": [ "Glob", "Bash(make *)", "Bash(python *)", 7 ],
    "deny": [ "Read(C:/x/secret/**)" ],
    "defaultMode": "plan"
  }
}
"@
[IO.File]::WriteAllText((Join-Path $homeP 'settings.json'), $foundP, $enc)
$hashP = Hash (Join-Path $homeP 'settings.json')
$beforeP = Snapshot $homeP
$r = Install $twins $homeP @('-Adopt', '-Preview')
Show 'adopt, the preview' $r 'would adopt'
Case 'adopt, the preview: each entry it would adopt named, the one the lint refuses named so' ((Has $r 'would adopt -> allow: Bash(make *)') -and (Has $r 'would adopt -> deny: Read(C:/x/secret/**)') -and (Has $r ('would adopt -> env: METHOD_PUSH_REPOS = ' + $tRepo.Replace('\', '/') + ';C:/x/pushed-repo')) -and @($r.lines | Where-Object { $_.StartsWith('would adopt -> allow: Bash(python *) (the lint would refuse it: allow: Bash(python *) opens') }).Count -eq 1 -and -not (Has $r 'would adopt -> allow: Glob'))
Case 'adopt, the preview: what it does not take named' ((Has $r '  not adopted, not a text -> allow: 7') -and (Has $r '  not adopted, a permissions entry the own file does not hold -> defaultMode: "plan"'))
Case 'adopt, the preview: nothing written' ($r.code -eq 0 -and -not (Test-Path -LiteralPath $ownFile) -and (Snapshot $homeP) -eq $beforeP -and (Last $r).StartsWith('nothing changed (preview)'))
$r = Install $twins $homeP @('-Adopt')
Show 'adopt' $r 'adopted'
$oP = $null
try { $oP = [IO.File]::ReadAllText($ownFile) | ConvertFrom-Json } catch { }
Case 'adopt: the own file written with each entry, the settings unchanged' ($r.code -eq 0 -and $oP -and (@($oP.permissions.allow) -join '|') -ceq 'Bash(make *)|Bash(python *)' -and (@($oP.permissions.deny) -join '|') -ceq 'Read(C:/x/secret/**)' -and $oP.env.METHOD_PUSH_REPOS -ceq ($tRepo.Replace('\', '/') + ';C:/x/pushed-repo') -and -not ($oP.env.PSObject.Properties.Name -contains 'OTHER') -and (Hash (Join-Path $homeP 'settings.json')) -eq $hashP -and (Snapshot $homeP) -eq $beforeP)
Case 'adopt: the last line names the file, the count, the lint''s refusal' ((Last $r).StartsWith(('adopted -> {0} (4 entries); no settings changed' -f $ownFile)) -and (Last $r).Contains('the lint refuses some of it'))
$ownBytes = Hash $ownFile
$r = Install $twins $homeP @('-Adopt')
Case 'adopt, again: nothing twice, the own file the same bytes' ($r.code -eq 0 -and (Last $r).StartsWith('nothing adopted: ') -and (Last $r).Contains('(4 already in the own file)') -and (Hash $ownFile) -eq $ownBytes)
# The install then holds his rules to the lint: the refused one named as his, nothing installed; mended, installed.
$r = Install $twins $homeP @('-Replace')
Case 'adopt, then the install: the rule the lint refuses named as his, nothing installed' ($r.code -ne 0 -and @($r.lines | Where-Object { $_.StartsWith('allow: Bash(python *) opens') -and $_.EndsWith('(a rule of the owner''s own, local/settings.own.json)') }).Count -eq 1 -and (Hash (Join-Path $homeP 'settings.json')) -eq $hashP)
$adoptedText = if (Test-Path -LiteralPath $ownFile) { [IO.File]::ReadAllText($ownFile) } else { '{}' }
$mended = $adoptedText.Replace(",`r`n      `"Bash(python *)`"", '')
$mendedObj = $null
try { $mendedObj = $mended | ConvertFrom-Json } catch { }
Case 'adopt: the own file one entry a line, the refused one removable by hand' ($mended -cne $adoptedText -and $null -ne $mendedObj)
[IO.File]::WriteAllText($ownFile, $mended, $enc)
$r = Install $twins $homeP @('-Replace')
$sP = $null
try { $sP = [IO.File]::ReadAllText((Join-Path $homeP 'settings.json')) | ConvertFrom-Json } catch { }
Case 'adopt, mended, then the install: his rules in the settings written, none named as not carried' ($r.code -eq 0 -and (Last $r).StartsWith('installed -> ') -and $sP -and @($sP.permissions.allow)[-1] -ceq 'Bash(make *)' -and @($sP.permissions.deny)[-1] -ceq 'Read(C:/x/secret/**)' -and -not (Has $r '  not carried, a rule of its own -> allow: Bash(make *)') -and -not (Has $r '  not carried, a rule of its own -> deny: Read(C:/x/secret/**)'))
if (Test-Path -LiteralPath $ownFile) { Remove-Item -LiteralPath $ownFile -Force }

# A skill of the owner's own under the user-level skills folder: its script looked for where it stands, a skill of
# the repository's still in the repository. A data folder of his: named nowhere, red; named in a sentence of his
# auto mode, green. Each own file under target/ (-Own), the clone's local/ never read.
$homeQ = Join-Path $base 'home-q'
$qOwn = Join-Path $homeQ 'settings.own.json'
$qSkills = Join-Path $homeQ 'skills'
New-Item -ItemType Directory -Force -Path (Join-Path $qSkills 'mine\scripts') | Out-Null
[IO.File]::WriteAllText((Join-Path $qSkills 'mine\scripts\run.ps1'), "<#`r`n.SYNOPSIS`r`n    A script of a skill of his own.`r`n#>`r`n", $enc)
$mineRule = 'PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File <USER_SKILLS>/mine/scripts/run.ps1 *)'
$goneRule = 'PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File <USER_SKILLS>/mine/scripts/gone.ps1 *)'
$diskRule = 'PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File <USER_SKILLS>/disk/scripts/nothere.ps1 *)'
$mineWritten = Expand-ListsLine $mineRule $tRepo $qSkills -Shell
$goneWritten = Expand-ListsLine $goneRule $tRepo $qSkills -Shell
$diskWritten = Expand-ListsLine $diskRule $tRepo $qSkills -Shell
$hisSentence = 'Writing, moving or deleting anything under C:/x/his-data from an agent'
$qEnv = '"env": { "METHOD_DATA_FOLDERS": "C:/x/his-data" }'
[IO.File]::WriteAllText($qOwn, ('{ "permissions": { "allow": [ "' + $mineRule + '" ] }, ' + $qEnv + ' }'), $enc)
$r = Install $twins $homeQ @('-Own', $qOwn)
Show 'his skill, his data folder named nowhere' $r 'never: the data folder'
Case 'a data folder of his named in no deny rule and no sentence: the lint red, nothing installed' ($r.code -ne 0 -and (Has $r 'never: the data folder C:/x/his-data is not named in deny or hard_deny') -and (Last $r).StartsWith('nothing changed: ') -and -not (Test-Path -LiteralPath (Join-Path $homeQ 'settings.json')))
Case 'a skill of his own, its script where the rule says: no finding on it' (-not (Has $r ('allow: ' + $mineWritten)))
[IO.File]::WriteAllText($qOwn, ('{ "permissions": { "allow": [ "' + $mineRule + '", "' + $goneRule + '", "' + $diskRule + '" ] }, ' + $qEnv + ', "autoMode": { "hard_deny": [ "' + $hisSentence + '" ] } }'), $enc)
$r = Install $twins $homeQ @('-Own', $qOwn)
Show 'his skill, a script not there' $r 'allow: '
Case 'a skill of his own, its script not there: red, named with the path as written, as his' ($r.code -ne 0 -and @($r.lines | Where-Object { $_.StartsWith('allow: ' + $goneWritten + ' names ' + $qSkills.Replace('\', '/') + '/mine/scripts/gone.ps1, which does not exist') -and $_.EndsWith('(a rule of the owner''s own, local/settings.own.json)') }).Count -eq 1 -and -not (Has $r ('allow: ' + $mineWritten)) -and -not (Test-Path -LiteralPath (Join-Path $homeQ 'settings.json')))
Case 'a skill of the repository under the user skills folder: looked for in the repository, as before' (Has $r ('allow: ' + $diskWritten + ' names ' + $tFwd + '/claude-code/skills/disk/scripts/nothere.ps1, which does not exist'))
Case 'a data folder of his named in a sentence of his: no finding on it' (-not (Has $r 'never: the data folder'))
[IO.File]::WriteAllText($qOwn, ('{ "permissions": { "allow": [ "' + $mineRule + '" ] }, ' + $qEnv + ', "autoMode": { "hard_deny": [ "' + $hisSentence + '" ] } }'), $enc)
$r = Install $twins $homeQ @('-Own', $qOwn)
$sQ = $null
try { $sQ = [IO.File]::ReadAllText((Join-Path $homeQ 'settings.json')) | ConvertFrom-Json } catch { }
Case 'his skill''s script there, his data folder in his sentence: the lint green, both in the settings written' ($r.code -eq 0 -and (Last $r).StartsWith('installed -> ') -and $sQ -and @($sQ.permissions.allow)[-1] -ceq $mineWritten -and @($sQ.autoMode.hard_deny)[-1] -ceq $hisSentence -and $sQ.env.METHOD_DATA_FOLDERS -ceq 'C:/x/his-data')
# An open folder of his (env.METHOD_DATA_OPEN, hooks C-5.15): inside his data folder, no deny rule and no sentence of
# its own, green and carried; in no data folder, red, named as his, nothing changed.
[IO.File]::WriteAllText($qOwn, ('{ "permissions": { "allow": [ "' + $mineRule + '" ] }, "env": { "METHOD_DATA_FOLDERS": "C:/x/his-data", "METHOD_DATA_OPEN": "C:/x/his-data/notes" }, "autoMode": { "hard_deny": [ "' + $hisSentence + '" ] } }'), $enc)
$r = Install $twins $homeQ @('-Own', $qOwn)
$sQ = $null
try { $sQ = [IO.File]::ReadAllText((Join-Path $homeQ 'settings.json')) | ConvertFrom-Json } catch { }
Case 'an open folder of his inside his data folder, no rule of its own: no finding, named, carried into the settings' ($r.code -eq 0 -and (Last $r).StartsWith('installed -> ') -and -not (Has $r 'never: the open folder') -and (Has $r 'own -> env: METHOD_DATA_OPEN = C:/x/his-data/notes') -and $sQ -and $sQ.env.METHOD_DATA_OPEN -ceq 'C:/x/his-data/notes')
$hashQ = Hash (Join-Path $homeQ 'settings.json')
[IO.File]::WriteAllText($qOwn, ('{ "permissions": { "allow": [ "' + $mineRule + '" ] }, "env": { "METHOD_DATA_FOLDERS": "C:/x/his-data", "METHOD_DATA_OPEN": "C:/x/elsewhere/notes" }, "autoMode": { "hard_deny": [ "' + $hisSentence + '" ] } }'), $enc)
$r = Install $twins $homeQ @('-Own', $qOwn)
Show 'his open folder in no data folder' $r 'never: the open folder'
Case 'an open folder of his in no data folder: the lint red naming it as his, nothing changed' ($r.code -ne 0 -and @($r.lines | Where-Object { $_.StartsWith('never: the open folder C:/x/elsewhere/notes lies in no data folder') -and $_.EndsWith('(an open folder of the owner''s own METHOD_DATA_OPEN, local/settings.own.json)') }).Count -eq 1 -and (Last $r).StartsWith('nothing changed: ') -and (Hash (Join-Path $homeQ 'settings.json')) -eq $hashQ)

# Adopting an open folder from someone's settings (C-4.15): the preview names it, the run writes it into the own
# file beside his data folder, the install's preview names it carried.
$homeS = Join-Path $base 'home-s'
$sOwn = Join-Path $homeS 'settings.own.json'
New-Item -ItemType Directory -Force -Path $homeS | Out-Null
$foundS = '{ "env": { "METHOD_DATA_FOLDERS": "C:/x/s-data", "METHOD_DATA_OPEN": "C:/x/s-data/notes" }, "autoMode": { "hard_deny": [ "Writing, moving or deleting anything under C:/x/s-data from an agent" ] } }'
[IO.File]::WriteAllText((Join-Path $homeS 'settings.json'), $foundS, $enc)
$hashS = Hash (Join-Path $homeS 'settings.json')
$r = Install $twins $homeS @('-Own', $sOwn, '-Adopt', '-Preview')
Show 'adopt an open folder, the preview' $r 'would adopt'
Case 'adopt an open folder, the preview: named, nothing written' ($r.code -eq 0 -and (Has $r 'would adopt -> env: METHOD_DATA_OPEN = C:/x/s-data/notes') -and (Has $r 'would adopt -> env: METHOD_DATA_FOLDERS = C:/x/s-data') -and -not (Test-Path -LiteralPath $sOwn) -and (Last $r).StartsWith('nothing changed (preview)'))
$r = Install $twins $homeS @('-Own', $sOwn, '-Adopt')
$oS = $null
try { $oS = [IO.File]::ReadAllText($sOwn) | ConvertFrom-Json } catch { }
Case 'adopt an open folder: written into the own file, the settings unchanged' ($r.code -eq 0 -and (Has $r 'adopted -> env: METHOD_DATA_OPEN = C:/x/s-data/notes') -and $oS -and $oS.env.METHOD_DATA_OPEN -ceq 'C:/x/s-data/notes' -and $oS.env.METHOD_DATA_FOLDERS -ceq 'C:/x/s-data' -and (Hash (Join-Path $homeS 'settings.json')) -eq $hashS)
$r = Install $twins $homeS @('-Own', $sOwn, '-Preview')
Case 'adopt an open folder, then the install''s preview: named carried, the lint green' ((Has $r 'own -> env: METHOD_DATA_OPEN = C:/x/s-data/notes') -and (Has $r 'settings: ') -and -not (Has $r 'never: the open folder') -and (Hash (Join-Path $homeS 'settings.json')) -eq $hashS)

# His sentences adopted from someone's settings: the preview names each with its list and writes nothing; the run
# writes them into the own file in their lists and changes no settings; a second run adopts nothing twice; then installed.
$homeR = Join-Path $base 'home-r'
$rOwn = Join-Path $homeR 'settings.own.json'
New-Item -ItemType Directory -Force -Path $homeR | Out-Null
$foundR = @'
{
  "autoMode": {
    "allow": [ "$defaults", "Running his own tool in a project of his" ],
    "soft_deny": [ 5 ],
    "hard_deny": [ "Writing, moving or deleting anything under C:/x/secret from an agent" ],
    "environment": [ "his machine" ]
  },
  "permissions": { "allow": [ "Glob" ] }
}
'@
[IO.File]::WriteAllText((Join-Path $homeR 'settings.json'), $foundR, $enc)
$hashR = Hash (Join-Path $homeR 'settings.json')
$beforeR = Snapshot $homeR
$r = Install $twins $homeR @('-Own', $rOwn, '-Adopt', '-Preview')
Show 'adopt sentences, the preview' $r 'would adopt'
Case 'adopt his sentences, the preview: each named with its list, what it does not take named, nothing written' ((Has $r 'would adopt -> autoMode.allow: Running his own tool in a project of his') -and (Has $r 'would adopt -> autoMode.hard_deny: Writing, moving or deleting anything under C:/x/secret from an agent') -and -not (Has $r 'would adopt -> autoMode.allow: $defaults') -and (Has $r '  not adopted, not a text -> autoMode.soft_deny: 5') -and (Has $r '  not adopted, an auto mode entry the own file does not hold -> environment: ') -and $r.code -eq 0 -and (Snapshot $homeR) -eq $beforeR -and (Last $r).StartsWith('nothing changed (preview)'))
$r = Install $twins $homeR @('-Own', $rOwn, '-Adopt')
Show 'adopt sentences' $r 'adopted'
$oR = $null
try { $oR = [IO.File]::ReadAllText($rOwn) | ConvertFrom-Json } catch { }
Case 'adopt his sentences: written into the own file in their lists, the settings unchanged' ($r.code -eq 0 -and $oR -and (@($oR.autoMode.allow) -join '|') -ceq 'Running his own tool in a project of his' -and (@($oR.autoMode.hard_deny) -join '|') -ceq 'Writing, moving or deleting anything under C:/x/secret from an agent' -and -not ($oR.autoMode.PSObject.Properties.Name -contains 'soft_deny') -and -not ($oR.autoMode.PSObject.Properties.Name -contains 'environment') -and (Hash (Join-Path $homeR 'settings.json')) -eq $hashR -and (Last $r).StartsWith(('adopted -> {0} (2 entries); no settings changed' -f $rOwn)))
$rOwnBytes = Hash $rOwn
$r = Install $twins $homeR @('-Own', $rOwn, '-Adopt')
Case 'adopt his sentences, again: nothing twice, the own file the same bytes' ($r.code -eq 0 -and (Last $r).StartsWith('nothing adopted: ') -and (Last $r).Contains('(2 already in the own file)') -and (Hash $rOwn) -eq $rOwnBytes)
$r = Install $twins $homeR @('-Own', $rOwn, '-Replace')
$sR = $null
try { $sR = [IO.File]::ReadAllText((Join-Path $homeR 'settings.json')) | ConvertFrom-Json } catch { }
Case 'adopt his sentences, then the install: each named, last in its list in the settings written' ($r.code -eq 0 -and (Last $r).StartsWith('installed -> ') -and (Has $r 'own -> autoMode.allow: Running his own tool in a project of his') -and $sR -and @($sR.autoMode.allow)[-1] -ceq 'Running his own tool in a project of his' -and @($sR.autoMode.hard_deny)[-1] -ceq 'Writing, moving or deleting anything under C:/x/secret from an agent')

# The walk's step on rules of one's own: the sample's rules adopted into an own file inside the sample (-Own), then
# installed with them; the clone's local/ never written.
$r = Walk-Sample
$walkOwn = Join-Path $walkDir 'settings.own.json'
$r = Install $copy $walkDir @('-Own', $walkOwn, '-Adopt')
Show 'the walk, adopt' $r 'adopted'
Case 'the walk, adopt: the sample''s three rules adopted into the file given, the clone''s local/ untouched' ($r.code -eq 0 -and (Has $r 'adopted -> allow: Bash(npm test *)') -and (Has $r 'adopted -> allow: Bash(make *)') -and (Has $r 'adopted -> deny: Read(./private/**)') -and (Last $r).StartsWith(('adopted -> {0} (3 entries)' -f $walkOwn)) -and -not (Test-Path -LiteralPath (Join-Path $copy 'local\settings.own.json')))
$r = Install $copy $walkDir @('-Own', $walkOwn, '-Replace')
$sW = $null
try { $sW = [IO.File]::ReadAllText((Join-Path $walkDir 'settings.json')) | ConvertFrom-Json } catch { }
Case 'the walk, then the install: each rule named, then in the settings written' ($r.code -eq 0 -and (Has $r 'own -> allow: Bash(npm test *)') -and (Last $r).StartsWith('installed -> ') -and $sW -and (@($sW.permissions.allow) -contains 'Bash(npm test *)') -and (@($sW.permissions.allow) -contains 'Bash(make *)') -and (@($sW.permissions.deny) -contains 'Read(./private/**)'))
$r = Walk-Sample

# Claude Code added to a project of the method (add-to-project.ps1): a project made by start/new-project.ps1 in a
# folder whose name holds a space, then the step run on it, again, on a project holding a CLAUDE.md of its own, as a
# preview, and on a folder that is no project.
$add = Join-Path $repo 'claude-code\install\add-to-project.ps1'
function Add-To([string] $folder, [string[]] $more = @()) {
    $ErrorActionPreference = 'Continue'
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $add -Path $folder @more 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
function New-MethodProject([string] $folder) {
    $ErrorActionPreference = 'Continue'
    $null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'start\new-project.ps1') -Path $folder -Name 'sample' 2>&1
}
$added = @('CLAUDE.md', '.claude/settings.json', 'scripts/hooks/guard_edits.ps1', 'scripts/read_feedback.ps1')
$projK = Join-Path $base 'project k'
New-MethodProject $projK
$r = Add-To $projK
Case 'add to a project: exit 0, one wrote line a file, the line added to .gitignore, the last line naming the folder' ($r.code -eq 0 -and (Last $r) -eq ('Claude Code added -> ' + $projK) -and @($added | Where-Object { $r.lines -contains ('wrote -> ' + $_) }).Count -eq $added.Count -and $r.lines -contains 'added -> .gitignore (.claude/worktrees/)')
$pointerLines = @()
if (Test-Path -LiteralPath (Join-Path $projK 'CLAUDE.md')) { $pointerLines = @([IO.File]::ReadAllText((Join-Path $projK 'CLAUDE.md')).Replace("`r`n", "`n").TrimEnd("`n") -split "`n") }
Case 'add to a project: CLAUDE.md two lines, each pointing at AGENTS.md' ($pointerLines.Count -eq 2 -and @($pointerLines | Where-Object { $_.Contains('AGENTS.md') }).Count -eq 2)
$wiredK = $false
try {
    $sK = [IO.File]::ReadAllText((Join-Path $projK '.claude\settings.json')) | ConvertFrom-Json
    $preK = @($sK.hooks.PreToolUse | Where-Object { $_.matcher -match 'Edit' -and $_.matcher -match 'Write' } | ForEach-Object { $_.hooks } | Where-Object { $_.command -match 'scripts/hooks/guard_edits\.ps1' -and $_.command -notmatch '-Grant' })
    $postK = @($sK.hooks.PostToolUse | Where-Object { $_.matcher -match 'Edit' -and $_.matcher -match 'Write' } | ForEach-Object { $_.hooks } | Where-Object { $_.command -match 'scripts/hooks/guard_edits\.ps1.*-Grant' })
    $wiredK = $preK.Count -eq 1 -and $postK.Count -eq 1
} catch { $wiredK = $false }
Case 'add to a project: the edit guard wired before an edit and after it, the settings read as JSON' $wiredK
Case 'add to a project: the edit guard and the feedback reader the same bytes as this repository''s' ((Hash (Join-Path $projK 'scripts\hooks\guard_edits.ps1')) -eq (Hash (Join-Path $repo 'claude-code\hooks\guard_edits.ps1')) -and (Hash (Join-Path $projK 'scripts\read_feedback.ps1')) -eq (Hash (Join-Path $repo 'claude-code\skills\feedback\scripts\read_feedback.ps1')))
$ignoreK = @([IO.File]::ReadAllText((Join-Path $projK '.gitignore')).Replace("`r`n", "`n") -split "`n" | Where-Object { $_ })
Case 'add to a project: .gitignore keeps its lines and ignores the worktrees'' folder' (($ignoreK -join '|') -eq 'target/|.claude/worktrees/')
$beforeK = Snapshot $projK
$r = Add-To $projK
Case 'add to a project, a second run: each file kept and named, .gitignore kept, no byte changed' ($r.code -eq 0 -and @($added | Where-Object { $r.lines -contains ('kept -> ' + $_) }).Count -eq $added.Count -and @($r.lines | Where-Object { $_ -match '^(wrote|added) -> ' }).Count -eq 0 -and (Has $r 'kept -> .gitignore') -and (($beforeK -join "`n") -ceq ((Snapshot $projK) -join "`n")))
$projL = Join-Path $base 'project l'
New-MethodProject $projL
[IO.File]::WriteAllText((Join-Path $projL 'CLAUDE.md'), "# a guide of its own`n", $enc)
$ownL = Hash (Join-Path $projL 'CLAUDE.md')
$r = Add-To $projL
Case 'add to a project holding a CLAUDE.md of its own: kept to the byte and named, the other files written' ($r.code -eq 0 -and $r.lines -contains 'kept -> CLAUDE.md' -and (Hash (Join-Path $projL 'CLAUDE.md')) -eq $ownL -and @($added | Where-Object { $_ -ne 'CLAUDE.md' } | Where-Object { $r.lines -contains ('wrote -> ' + $_) }).Count -eq 3)
$projM = Join-Path $base 'project m'
New-MethodProject $projM
$beforeM = Snapshot $projM
$r = Add-To $projM @('-Preview')
Case 'add to a project, the preview: one would write line a file and the line it would add, nothing written' ($r.code -eq 0 -and @($added | Where-Object { $r.lines -contains ('would write -> ' + $_) }).Count -eq $added.Count -and $r.lines -contains 'would add -> .gitignore (.claude/worktrees/)' -and (Last $r) -eq 'nothing written' -and (($beforeM -join "`n") -ceq ((Snapshot $projM) -join "`n")))
$notProject = Join-Path $base 'not a project'
New-Item -ItemType Directory -Force -Path $notProject | Out-Null
$r = Add-To $notProject
Case 'add to a folder that is no project of the method: refused in one sentence, nothing written' ($r.code -eq 1 -and @($r.lines | Where-Object { $_.Trim() }).Count -eq 1 -and (Last $r) -match '^refused: .*no status\.yaml.*; nothing written$' -and @(Get-ChildItem -LiteralPath $notProject -Force).Count -eq 0)


if (-not $Keep) { Remove-Box }
if ($script:failed.Count) {
    Write-Output ('install: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('install: ALL GREEN ({0} cases)' -f $script:cases)
exit 0
