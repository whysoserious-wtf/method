<#
.SYNOPSIS
    Lints claude-code/lists/settings.user.json before it is installed: the gate on the gate.

.DESCRIPTION
    Checks, in order: the file is valid JSON; every `Bash(...)` line of the ask list has its exact
    `PowerShell(...)` twin and every `Bash(rm -rf ...)` deny has a `PowerShell(Remove-Item ...)`
    deny; the ask list names claude-code/install/sync-claude.ps1 and
    claude-code/hooks/grant.ps1 on both shells; every shell rule of the allow, ask and deny lists is in
    the prefix form (its one star last, after a space; the check tried first on rules made for it); the
    disk skill's remover prune.ps1 is in the ask list on both shells in each spelling of a skill's
    script, and no allow rule names it; no allow rule opens a door the shell hook or a
    prompt must keep (an interpreter, a shell, git, cargo or npm whole, a writing command, a
    powershell call other than one script by its path); no allow rule lets an install run (npm ci,
    cmake --build, code --install-extension: ask rules on both shells, the check tried first on
    rules made for it); every .ps1 an allow rule names exists (under the user-level skills folder, in the
    repository's skill folder when it is a skill of this repository, else where it stands);
    the four hooks are wired (the asks hook on PermissionRequest and with -Grant on PostToolUse,
    the shell hook, the edit guard and the read guard on PreToolUse, the three blocking on their own
    failure) and each hook file exists; the kinds the asks hook never grants are each in its list and named in the
    ask, deny or hard_deny lists (a git call given a configuration aside: the shell hook asks for it
    itself), the data folders named once in env.METHOD_DATA_FOLDERS, read by the hook, each named
    in deny or hard_deny too, and each open folder of env.METHOD_DATA_OPEN inside one (no deny rule of
    its own needed); the layer's own files are under `ask` rows of status.yaml; and every line
    of claude-code/lists/everyday_calls.txt gets the verdict it expects from the rules, matched as Claude Code
    matches them, and the shell hook together. Prints one line per finding and exits 1; or
    "settings: N checks green" and exits 0. Run by claude-code/install/sync-claude.ps1, which installs nothing
    on a finding, and by the gate.
    The lint reads the file as the install writes it: the placeholders <METHOD> and <USER_SKILLS>
    written by claude-code/lists/placeholder.ps1 with the folders given (-Folder, -Skills), so what is checked
    is what lands on the machine. It also checks that the source names its repository only by the
    placeholder, that a rule naming a skill's script in the repository's folder has its twin in
    the user-level skills folder and back, and that no script under claude-code/skills/ calls the
    install or the grant (a script there is no prompt's business).
    Given the owner's own file (-Own, or its text by -OwnText: the install's), the lint reads the lists with
    his entries merged as the install merges them (claude-code/lists/own.ps1), his sentences for the auto mode
    among them: every check holds on the whole as it will land (a data folder named in a hard_deny sentence of his
    is named as in one of the lists'), and a finding that names a rule of his says it is his. The everyday calls
    alone are judged on the lists as the repository holds them, his file not merged in, the shell hook's own values
    (the repositories he may push, his data folders, his documentation hosts) the lists' too: a rule or a value of
    his is his choice, held by the other checks. Without it, the lists alone everywhere. Last, no file under local/ is tracked by git but
    local/README.md and local/logs/.gitkeep (git not there, or the folder in no repository: nothing to check).

.PARAMETER Folder
    The repository written for <METHOD>. Default: the repository this script sits in, at its real
    place (any junction on its way followed).
.PARAMETER Skills
    The user-level skills folder written for <USER_SKILLS>. Default: ~/.claude/skills.
.PARAMETER Own
    The owner's own file to merge into the lists before the checks. Default: none, the lists alone.
.PARAMETER OwnText
    Its text, in place of a file (the install passes the text it read).
#>
param([string]$Folder = '', [string]$Skills = '', [string]$Own = '', [string]$OwnText = '')
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\hooks\repo_root.ps1')
. (Join-Path $PSScriptRoot 'placeholder.ps1')
$ownGiven = $PSBoundParameters.ContainsKey('Own') -or $PSBoundParameters.ContainsKey('OwnText')
# The script sits in claude-code/lists/: the repository is two levels up.
$repo = Split-Path -Parent (Split-Path -Parent (Resolve-RealPath $PSScriptRoot))
if (-not $Folder) { $Folder = $repo }
if (-not $Skills) { $Skills = Join-Path $env:USERPROFILE '.claude\skills' }
$Folder = [IO.Path]::GetFullPath($Folder).TrimEnd('\', '/')
$Skills = [IO.Path]::GetFullPath($Skills).TrimEnd('\', '/')
$fwdFolder = $Folder.Replace('\', '/')
$fwdSkills = $Skills.Replace('\', '/')
$source = Join-Path $repo 'claude-code\lists\settings.user.json'
$asksHook = Join-Path $repo 'claude-code\hooks\asks.ps1'
$shellHook = Join-Path $repo 'claude-code\hooks\one_command.ps1'
$everyday = Join-Path $repo 'claude-code\lists\everyday_calls.txt'
$findings = @()
$checks = 0
# The ellipsis by its code: the source stays ASCII.
$ellipsis = [string] [char] 0x2026

$raw = Get-Content -LiteralPath $source -Raw -Encoding UTF8
try { $s = (Expand-ListsJson $raw $Folder $Skills) | ConvertFrom-Json }
catch { $m = ($_.Exception.Message -split "`r?`n")[0]; if ($m.Length -gt 200) { $m = $m.Substring(0, 200) + $ellipsis }; Write-Output ("settings: not valid JSON: {0}" -f $m); exit 1 }
$checks++
# The lists alone, as the repository holds them with the placeholders written: the everyday calls are judged on them.
$listsAlone = $s

# The owner's own file, when given, merged as the install merges it (claude-code/lists/own.ps1): every check
# below but the everyday calls reads the whole as it will land, and a finding naming a rule of his says it is his.
$ownTexts = @()
$ownEnv = @{}
$ownMark = ' (a rule of the owner''s own, local/settings.own.json)'
if ($ownGiven) {
    . (Join-Path $PSScriptRoot 'own.ps1')
    $read = if ($PSBoundParameters.ContainsKey('OwnText')) { Read-OwnText $OwnText } else { Read-OwnSettings $Own }
    if ($read.state -eq 'bad') { Write-Output ('settings: the own file is not valid JSON: {0}' -f $read.why); exit 1 }
    $checks++
    if ($read.state -eq 'ok') {
        $entries = Get-OwnEntries $read.obj
        try {
            $merged = Merge-OwnSettings (Expand-ListsJson $raw $Folder $Skills) $entries $Folder $Skills
            $s = $merged.text | ConvertFrom-Json
        }
        catch { Write-Output ('settings: the own file cannot be merged into the lists: {0}' -f (($_.Exception.Message -split "`r?`n")[0])); exit 1 }
        $ownTexts = @($merged.added | ForEach-Object { [string] $_.text })
        foreach ($e in @($entries.env)) { if ($OwnEnvNames -ccontains $e.name -and -not $ownEnv.ContainsKey($e.name)) { $ownEnv[$e.name] = [string] $e.value } }
    }
}

# No fixed folder: the source names its repository only as <METHOD>, in no spelling of the folder.
$checks++
foreach ($form in @($fwdFolder, $Folder.Replace('/', '\'), (ConvertTo-FolderStyle $Folder 'bash'))) {
    $esc = $form.Replace('\', '\\')
    $hit = $false
    foreach ($f in @($form, $esc)) { if ([regex]::IsMatch($raw, [regex]::Escape($f) + '(?![A-Za-z0-9_.-])', 'IgnoreCase')) { $hit = $true } }
    if ($hit) { $findings += ('placeholder: the source names the folder {0}; write <METHOD>' -f $form) }
}
if ($raw.IndexOf('<METHOD>') -lt 0) { $findings += 'placeholder: the source holds no <METHOD>' }

# The twins: the Bash tool and the PowerShell tool are two tools; a rule covers one.
$ask = @($s.permissions.ask)
$deny = @($s.permissions.deny)
$allow = @($s.permissions.allow)
foreach ($r in $ask) {
    if ($r -notmatch '^Bash\((.*)\)$') { continue }
    $checks++
    $twin = 'PowerShell({0})' -f $Matches[1]
    if ($ask -notcontains $twin) { $findings += ('ask: {0} has no twin {1}' -f $r, $twin) }
}
foreach ($r in $deny) {
    if ($r -notmatch '^Bash\((.*)\)$') { continue }
    $checks++
    $inner = $Matches[1]
    if ($inner -like 'rm -rf*') {
        $twins = @($deny | Where-Object { $_ -like 'PowerShell(Remove-Item*' })
        if ($twins.Count -eq 0) { $findings += ('deny: {0} has no PowerShell(Remove-Item ...) twin' -f $r) }
    }
    elseif ($deny -notcontains ('PowerShell({0})' -f $inner)) { $findings += ('deny: {0} has no PowerShell twin' -f $r) }
}

# Always asked: the install rewrites what every session reads, a grant is a
# yes given ahead; the ask list names each on both shells in the prefix form.
foreach ($script in 'claude-code/install/sync-claude.ps1', 'claude-code/hooks/grant.ps1') {
    $checks++
    $line = Expand-ListsLine ('powershell -NoProfile -ExecutionPolicy Bypass -File <METHOD>/{0} *' -f $script) $Folder $Skills -Shell
    foreach ($shell in @('Bash', 'PowerShell')) {
        if ($ask -notcontains ('{0}({1})' -f $shell, $line)) { $findings += ('ask: {0} is not in the {1} ask list in the prefix form' -f $script, $shell) }
    }
}

# The prefix form: a shell rule matches as a prefix only when its one star is its last character,
# after a space. A star glued to a word or in the middle of a path never fires: on an allow rule
# that is a prompt every time, on an ask rule a prompt lost, on a deny rule a refusal lost. A rule
# with no star is exact and fine. The deny list is read by the same rule (C-4.15): the shell hook
# refuses a recursive delete of a root whatever its spelling, so no deny rule needs the shell's star.
function Test-RuleShape([string]$r) {
    if ($r -notmatch '^(Bash|PowerShell)\((.*)\)$') { return $true }
    $inner = $Matches[2]
    $star = $inner.IndexOf('*')
    if ($star -lt 0) { return $true }
    return ($star -eq $inner.Length - 1 -and $inner.EndsWith(' *'))
}
# The check tried first on rules made for it, so a lint that stopped seeing a dead rule is a finding too.
$shapeCases = @(
    @{ rule = 'Bash(rm -rf /*)'; fires = $false }, @{ rule = 'PowerShell(Remove-Item -Recurse -Force C:\*)'; fires = $false },
    @{ rule = 'Bash(rm -rf C:*)'; fires = $false }, @{ rule = 'PowerShell(powershell -File C:/x/*/run.ps1 *)'; fires = $false },
    @{ rule = 'Bash(rm -rf /)'; fires = $true }, @{ rule = 'PowerShell(Format-Volume *)'; fires = $true }
)
foreach ($c in $shapeCases) {
    $checks++
    if ((Test-RuleShape $c.rule) -ne $c.fires) { $findings += ('shape: the lint''s own case {0} is {1}: the check of C-4.7 and C-4.15 is broken' -f $c.rule, $(if ($c.fires) { 'caught' } else { 'not caught' })) }
}
foreach ($list in @(@{ name = 'allow'; rules = $allow }, @{ name = 'ask'; rules = $ask }, @{ name = 'deny'; rules = $deny })) {
    foreach ($r in $list.rules) {
        if ($r -notmatch '^(Bash|PowerShell)\(') { continue }
        $checks++
        if (-not (Test-RuleShape $r)) {
            $findings += ('{0}: {1} is not in the prefix form (one star, last, after a space)' -f $list.name, $r)
        }
    }
}

# The disk skill's remover asks at every run: prune.ps1 is in the ask list on both shells, in each spelling a
# skill's script is called by (the repository's folder and the user-level skills folder, plain and in double
# quotes; backslashes; relative), and no allow rule names it.
$pruneForms = @(
    'powershell -NoProfile -ExecutionPolicy Bypass -File <METHOD>/claude-code/skills/disk/scripts/prune.ps1 *',
    'powershell -NoProfile -ExecutionPolicy Bypass -File "<METHOD>/claude-code/skills/disk/scripts/prune.ps1" *',
    'powershell -NoProfile -ExecutionPolicy Bypass -File <METHOD>\claude-code\skills\disk\scripts\prune.ps1 *',
    'powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/skills/disk/scripts/prune.ps1 *',
    'powershell -NoProfile -ExecutionPolicy Bypass -File <USER_SKILLS>/disk/scripts/prune.ps1 *',
    'powershell -NoProfile -ExecutionPolicy Bypass -File "<USER_SKILLS>/disk/scripts/prune.ps1" *')
foreach ($form in $pruneForms) {
    $checks++
    $line = Expand-ListsLine $form $Folder $Skills -Shell
    foreach ($shell in @('Bash', 'PowerShell')) {
        if ($ask -notcontains ('{0}({1})' -f $shell, $line)) { $findings += ('ask: {0}({1}) is missing: the disk skill''s remover asks at every run, on both shells' -f $shell, $line) }
    }
}
foreach ($r in $allow) {
    $checks++
    if ([string]$r -match '(?i)prune\.ps1') { $findings += ('allow: {0} names prune.ps1, the disk skill''s remover: it is asked at every run, never allowed' -f $r) }
}

# No wide door: an allow rule lets its program run with any arguments and the classifier never
# sees it, so none names an interpreter, a shell, a writing command, git (the shell hook judges
# it), cargo or npm whole; a powershell rule names one script by its path.
$wide = @('python', 'python3', 'py', 'node', 'deno', 'bun', 'npx', 'perl', 'ruby', 'php', 'lua', 'java',
    'bash', 'sh', 'zsh', 'cmd', 'pwsh', 'wsl', 'env', 'xargs', 'find', 'awk', 'sed', 'tee', 'cp', 'mv', 'rm', 'rmdir', 'mkdir',
    'touch', 'ln', 'dd', 'git', 'invoke-expression', 'iex', 'start-process', 'foreach-object', 'where-object', '%', '?',
    'set-content', 'add-content', 'out-file', 'tee-object', 'copy-item', 'move-item', 'new-item', 'rename-item', 'remove-item',
    'clear-content', 'set-item', 'invoke-webrequest', 'iwr', 'invoke-restmethod', 'irm', 'curl', 'wget')
foreach ($r in $allow) {
    if ($r -notmatch '^(Bash|PowerShell)\((.*)\)$') { continue }
    $checks++
    $inner = $Matches[2]
    $first = ($inner -split '\s+')[0].ToLowerInvariant()
    $why = ''
    if ($first -in $wide) { $why = 'an interpreter, a shell, git or a writing command' }
    elseif ($inner -in @('cargo *', 'cargo', 'npm *', 'npm run *', 'npm')) { $why = 'cargo or npm whole' }
    elseif ($first -in @('powershell', 'powershell.exe') -and $inner -notmatch '^powershell -NoProfile -ExecutionPolicy Bypass -File ([A-Za-z]:/\S+\.ps1|"[A-Za-z]:/[^"*]+\.ps1") \*$') { $why = 'a powershell call other than one script by its forward-slash path' }
    if ($why) { $findings += ('allow: {0} opens {1}: move it to ask or narrow it' -f $r, $why) }
}

# The scripts exist: every .ps1 an allow rule names is on disk, a path under the user-level skills
# folder whose first folder is a skill of this repository (a folder of claude-code/skills/ holding a
# SKILL.md) read as the repository's skill folder its junction will point to (the install makes the
# junctions after the lint); any other path under it, a skill of the owner's own, looked for where it
# stands. A path under another repository that is not on this machine is passed and counted in the
# green line.
function Get-RuleScript([string]$r) {
    if ($r -match '^(Bash|PowerShell)\(.*-File\s+"([^"]+\.ps1)"') { return $Matches[2] }
    if ($r -match '^(Bash|PowerShell)\(.*-File\s+(\S+\.ps1)\b') { return $Matches[2] }
    return $null
}
function Test-UnderFolder([string]$path, [string]$folder) {
    return $path.StartsWith($folder + '/', [StringComparison]::OrdinalIgnoreCase)
}
# A path under the user-level skills folder naming a skill of this repository: its first folder holds a SKILL.md
# in claude-code/skills/.
function Test-RepoSkillPath([string]$path) {
    if (-not (Test-UnderFolder $path $fwdSkills)) { return $false }
    $first = ($path.Substring($fwdSkills.Length + 1) -split '/')[0]
    if (-not $first -or $first -eq '.' -or $first -eq '..') { return $false }
    return (Test-Path -LiteralPath (Join-Path $Folder ('claude-code\skills\' + $first + '\SKILL.md')) -PathType Leaf)
}
$absent = 0
foreach ($r in $allow) {
    $path = Get-RuleScript $r
    if (-not $path) { continue }
    $checks++
    $onDisk = $path
    if (Test-RepoSkillPath $path) { $onDisk = $fwdFolder + '/claude-code/skills/' + $path.Substring($fwdSkills.Length + 1) }
    elseif (-not (Test-UnderFolder $path $fwdFolder) -and $path -match '^([A-Za-z]:/software/[^/]+)/' -and -not (Test-Path -LiteralPath $Matches[1])) { $absent++; continue }
    if (-not (Test-Path -LiteralPath $onDisk)) { $findings += ('allow: {0} names {1}, which does not exist' -f $r, $onDisk) }
}

# A skill's script in both folders: a rule naming <METHOD>/claude-code/skills/<name>/... has its twin
# naming <USER_SKILLS>/<name>/... (the same tool, the same quoting), and back, since the text a skill's
# call carries may be the junction's path or the repository's. A skill of the owner's own under the user-level
# skills folder has no folder in the repository, so no twin.
$inRepo = $fwdFolder + '/claude-code/skills/'
foreach ($r in $allow) {
    $path = Get-RuleScript $r
    if (-not $path) { continue }
    $other = $null
    if (Test-UnderFolder $path ($fwdFolder + '/claude-code/skills')) { $other =$fwdSkills + '/' + $path.Substring($inRepo.Length) }
    elseif (Test-RepoSkillPath $path) { $other = $inRepo + $path.Substring($fwdSkills.Length + 1) }
    if (-not $other) { continue }
    # The twin as the install writes it: a plain path whose folder holds a space is written in double quotes.
    if (-not $r.Contains('"' + $path + '"') -and $other.Contains(' ')) { $other = '"' + $other + '"' }
    $twin = $r.Replace($path, $other)
    if ((Test-UnderFolder $path ($fwdFolder + '/claude-code/skills')) -and $path -match '/scripts/test_[^/]+\.ps1$') { continue }
    $checks++
    if ($allow -notcontains $twin) { $findings += ('allow: {0} has no twin {1} (a skill''s script is named in the repository and in the user-level skills folder)' -f $r, $twin) }
}

# No script of a skill calls the install or the grant: those always prompt, and a
# script under claude-code/skills/ that runs one would be a way around the owner's yes.
$skillScripts = @()
if (Test-Path -LiteralPath (Join-Path $Folder 'claude-code\skills')) { $skillScripts = @(Get-ChildItem -LiteralPath (Join-Path $Folder 'claude-code\skills') -Recurse -File -Filter '*.ps1') }
foreach ($f in $skillScripts) {
    $checks++
    $t = [IO.File]::ReadAllText($f.FullName)
    foreach ($name in 'grant.ps1', 'sync-claude.ps1') {
        if ($t.IndexOf($name, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $findings += ('skills: {0} names {1}: a skill''s script never runs a script the ask list keeps' -f $f.FullName.Substring($Folder.Length + 1), $name) }
    }
}

# The hooks: wired, blocking on their own failure before a call, and their files there.
function Hooks([string]$event) {
    foreach ($g in @($s.hooks.$event)) {
        foreach ($h in @($g.hooks)) { [pscustomobject]@{ matcher = [string]$g.matcher; command = [string]$h.command; onFailure = [string]$h.onFailure } }
    }
}
$wired = @(
    @{ event = 'PermissionRequest'; file = 'asks.ps1';        grant = $false; match = '' }
    @{ event = 'PostToolUse';       file = 'asks.ps1';        grant = $true;  match = '' }
    @{ event = 'PreToolUse';        file = 'one_command.ps1'; grant = $false; match = 'Bash,PowerShell' }
    @{ event = 'PreToolUse';        file = 'guard_edits.ps1'; grant = $false; match = 'Edit,Write' }
    @{ event = 'PreToolUse';        file = 'guard_reads.ps1'; grant = $false; match = 'Read,Grep,Glob' }
)
foreach ($w in $wired) {
    $checks++
    $hit = @(Hooks $w.event | Where-Object {
        $h = $_
        $h.command -match ('claude-code/hooks/{0}' -f [regex]::Escape($w.file)) -and
        (($h.command -match '-Grant') -eq $w.grant) -and
        (-not $w.match -or @($w.match.Split(',') | Where-Object { $h.matcher -notmatch $_ }).Count -eq 0)
    })
    if ($hit.Count -eq 0) { $findings += ('hooks: {0} is not wired on {1}{2}' -f $w.file, $w.event, $(if ($w.grant) { ' with -Grant' } else { '' })); continue }
    if ($w.event -eq 'PreToolUse' -and @($hit | Where-Object { $_.onFailure -eq 'block' }).Count -eq 0) { $findings += ('hooks: {0} on PreToolUse does not block on its own failure ("onFailure": "block")' -f $w.file) }
}
foreach ($h in @(Hooks 'PermissionRequest') + @(Hooks 'PostToolUse') + @(Hooks 'PreToolUse')) {
    if ($h.command -match '-File\s+"([^"]+)"') { $path = $Matches[1] }
    elseif ($h.command -match '-File\s+(\S+)') { $path = $Matches[1] }
    else { continue }
    $checks++
    if (-not (Test-Path -LiteralPath $path)) { $findings += ('hooks: {0} does not exist' -f $path) }
}

# The never-granted kinds: the hook's list and the settings name the same things.
$never = ''
if (Test-Path -LiteralPath $asksHook) {
    $text = Get-Content -LiteralPath $asksHook -Raw
    if ($text -match "(?m)^\`$never = '(.*)'\s*$") { $never = $Matches[1] }
}
if (-not $never) { $findings += 'never: asks.ps1 has no $never line' }
$settingsText = (@($s.permissions.ask) + @($s.permissions.deny) + @($s.autoMode.hard_deny)) -join "`n"
$kinds = @(
    @{ name = 'a download or an install'; hook = 'cargo \(add\|install'; settings = 'cargo add|npm install|winget' }
    @{ name = 'an interpreter';           hook = 'python';               settings = 'python' }
    @{ name = 'a force push';             hook = '--force';              settings = 'push --force|force push' }
    @{ name = 'a history rewrite';        hook = 'rebase';               settings = 'rebase|history rewrite' }
    @{ name = 'a recursive delete';       hook = 'rm -r';                settings = 'rm -rf|Remove-Item' }
    @{ name = 'a key file';               hook = 'anthropic_key';        settings = 'anthropic_key' }
)
foreach ($k in $kinds) {
    $checks++
    if ($never -and $never -notmatch $k.hook) { $findings += ('never: {0} is not in asks.ps1''s list' -f $k.name) }
    if ($settingsText -notmatch $k.settings) { $findings += ('never: {0} is not named in ask, deny or hard_deny' -f $k.name) }
}
# The data folders are named once, in env.METHOD_DATA_FOLDERS (`;` between them, an empty value naming none): the
# asks hook reads them there, so the value must be present, and each folder is named in the deny or hard_deny
# lists too, by its path or its name. No folder name sits in the hook's pattern.
$checks++
$hasData = $s.env -and ($s.env.PSObject.Properties.Name -contains 'METHOD_DATA_FOLDERS')
if (-not $hasData) { $findings += 'never: a data folder: env.METHOD_DATA_FOLDERS is absent (an empty value names none); without it the asks hook grants nothing' }
if ($never -and (Test-Path -LiteralPath $asksHook) -and ([IO.File]::ReadAllText($asksHook)).IndexOf('Get-DataFolders') -lt 0) { $findings += 'never: a data folder: asks.ps1 does not read env.METHOD_DATA_FOLDERS (Get-DataFolders)' }
if ($hasData) {
    $denyText = (@($s.permissions.deny) + @($s.autoMode.hard_deny)) -join "`n"
    foreach ($d in @(([string] $s.env.METHOD_DATA_FOLDERS) -split ';' | Where-Object { $_.Trim() })) {
        $checks++
        $d = $d.Trim().Replace('\', '/').TrimEnd('/')
        $leaf = ($d -split '/')[-1]
        if ($denyText.IndexOf($d, [StringComparison]::OrdinalIgnoreCase) -lt 0 -and $denyText.IndexOf($leaf, [StringComparison]::OrdinalIgnoreCase) -lt 0) { $findings += ('never: the data folder {0} is not named in deny or hard_deny' -f $d) }
    }
}
# The open folders of a data folder, in env.METHOD_DATA_OPEN (hooks CONTRACT C-5.15): an open folder needs no deny
# rule and no sentence of its own; one that lies in no data folder (outside every one, or a data folder itself)
# opens nothing: a finding naming it.
function ConvertTo-LintFull([string] $One) {
    $one = $One.Trim().Trim('"', "'")
    if ($one -match '^/([A-Za-z])(/.*)?$') { $one = $Matches[1] + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
    try {
        if ($one -notmatch '^[A-Za-z]:[\\/]' -or $one.IndexOfAny([char[]]'*?') -ge 0) { return $null }
        $full = [IO.Path]::GetFullPath($one.Replace('/', '\'))
        if ($full.Length -gt 3) { $full = $full.TrimEnd('\') }
        return $full
    } catch { return $null }
}
if ($s.env -and ($s.env.PSObject.Properties.Name -contains 'METHOD_DATA_OPEN')) {
    $dataFull = @()
    if ($hasData) { foreach ($d in @(([string] $s.env.METHOD_DATA_FOLDERS) -split ';' | Where-Object { $_.Trim() })) { $f = ConvertTo-LintFull $d; if ($f) { $dataFull += $f } } }
    foreach ($o in @(([string] $s.env.METHOD_DATA_OPEN) -split ';' | Where-Object { $_.Trim() })) {
        $checks++
        $shown = $o.Trim().Replace('\', '/').TrimEnd('/')
        $full = ConvertTo-LintFull $o
        $inside = $false
        if ($full) { foreach ($d in $dataFull) { if ($full.StartsWith($d.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { $inside = $true } } }
        if (-not $inside) { $findings += ('never: the open folder {0} lies in no data folder of env.METHOD_DATA_FOLDERS: it opens nothing' -f $shown) }
    }
}

# The layer protects itself: the hooks, the lists and the table are under `ask` (or `locked`)
# rows, so an edit of them prompts and a shell write into them is refused.
$table = Join-Path $repo 'status.yaml'
$rowsText = if (Test-Path -LiteralPath $table) { Get-Content -LiteralPath $table -Encoding UTF8 } else { @() }
foreach ($p in 'claude-code/hooks', 'claude-code/lists', 'status.yaml') {
    $checks++
    $pattern = '^\s*[A-Za-z0-9_.-]+:\s*\{.*path:\s*' + [regex]::Escape($p) + '\s*[,}]'
    $row = @($rowsText | Where-Object { $_ -match $pattern })
    if (-not $row.Count -or $row[0] -notmatch 'edits:\s*(ask|locked)\b') { $findings += ('table: no row of status.yaml puts {0} under edits ask' -f $p) }
}

# The everyday calls: the rules as Claude Code matches them (deny, then ask, then allow; a pipe's
# every segment for an allow, any segment for a deny or an ask; a rule's star any text, a trailing
# ` *` the bare command too; PowerShell without case), with the shell hook's decision. They are judged on the lists
# alone ($listsAlone), the owner's own file never merged in: a rule or a value of his is his choice, held by the
# checks above, and the list is there to catch a change of the lists that flips a call of every day.
function ConvertTo-RuleRegex([string]$inner) {
    if ($inner.EndsWith(' *')) { return '^' + [regex]::Escape($inner.Substring(0, $inner.Length - 2)).Replace('\*', '.*') + '( .*)?$' }
    return '^' + [regex]::Escape($inner).Replace('\*', '.*') + '$'
}
function Get-Rules($list, [string]$tool) {
    return @(@($list) | Where-Object { $_ -match ('^{0}\((.*)\)$' -f $tool) } | ForEach-Object { $null = $_ -match '^[A-Za-z]+\((.*)\)$'; ConvertTo-RuleRegex $Matches[1] })
}
$ruleSets = @{}
foreach ($tool in 'Bash', 'PowerShell') { $ruleSets[$tool] = @{ deny = (Get-Rules @($listsAlone.permissions.deny) $tool); ask = (Get-Rules @($listsAlone.permissions.ask) $tool); allow = (Get-Rules @($listsAlone.permissions.allow) $tool) } }
function Test-AnyRule([string[]]$rules, [string]$seg, [string]$tool) {
    $opt = if ($tool -eq 'PowerShell') { 'IgnoreCase' } else { 'None' }
    foreach ($r in $rules) { if ([regex]::IsMatch($seg, $r, $opt)) { return $true } }
    return $false
}

# No allow rule installs (C-4.13): npm ci brings packages in and runs their scripts, a target of cmake
# --build can install outside the project, code --install-extension installs; each is an ask rule on
# both shells, and an allow rule that would let one of them run (its own prefix or a wider one, such
# as `cmake *`) is a finding. The check is tried first on rules made for it, so a lint that stopped
# seeing them is a finding too.
$installs = @(
    @{ prefix = 'npm ci'; calls = @('npm ci', 'npm ci --offline') }
    @{ prefix = 'cmake --build'; calls = @('cmake --build build') }
    @{ prefix = 'code --install-extension'; calls = @('code --install-extension some.extension') }
)
function Get-InstallDoor([string]$r) {
    if ($r -notmatch '^(Bash|PowerShell)\((.*)\)$') { return '' }
    $rx = ConvertTo-RuleRegex $Matches[2]
    foreach ($i in $installs) { foreach ($c in $i.calls) { if ([regex]::IsMatch($c, $rx, 'IgnoreCase')) { return $c } } }
    return ''
}
$installCases = @(
    @{ rule = 'Bash(npm ci *)'; door = $true }, @{ rule = 'PowerShell(npm ci --offline *)'; door = $true },
    @{ rule = 'Bash(cmake --build *)'; door = $true }, @{ rule = 'PowerShell(cmake *)'; door = $true },
    @{ rule = 'PowerShell(code --install-extension *)'; door = $true }, @{ rule = 'Bash(code *)'; door = $true },
    @{ rule = 'Bash(npm run build *)'; door = $false }, @{ rule = 'PowerShell(code --add *)'; door = $false }
)
foreach ($c in $installCases) {
    $checks++
    if ([bool](Get-InstallDoor $c.rule) -ne $c.door) { $findings += ('installs: the lint''s own case {0} is {1}: the check of C-4.13 is broken' -f $c.rule, $(if ($c.door) { 'not caught' } else { 'caught' })) }
}
foreach ($r in $allow) {
    if ($r -notmatch '^(Bash|PowerShell)\(') { continue }
    $checks++
    $door = Get-InstallDoor $r
    if ($door) { $findings += ('allow: {0} lets `{1}` run, an install: it is an ask rule (C-4.13); take it out of allow' -f $r, $door) }
}
foreach ($i in $installs) {
    $checks++
    foreach ($shell in 'Bash', 'PowerShell') {
        if ($ask -notcontains ('{0}({1} *)' -f $shell, $i.prefix)) { $findings += ('ask: {0}({1} *) is missing: an install asks on both shells (C-4.13)' -f $shell, $i.prefix) }
    }
}
if (-not (Test-Path -LiteralPath $shellHook)) { $findings += ('everyday: {0} not found' -f $shellHook) }
elseif (-not (Test-Path -LiteralPath $everyday)) { $findings += ('everyday: {0} not found' -f $everyday) }
else {
    . $shellHook -Lib
    # The hook's own values from the lists alone, the owner's file given or not (the machine's own file never read
    # here either, so the lint is the same on any machine).
    function Get-OwnEnvValue([string] $Repo, [string] $Name) { return $null }
    function Get-OwnRuleWords([string] $Repo) { return , @() }
    # The made-up data folder and open folder the list names (`data | <path>`, `open | <path>`): the shell hook
    # judges the everyday calls with them, whatever the lists' own value (the lists ship with none). Folders of
    # text only: nothing is made on the disk.
    $evData = @(); $evOpen = @()
    foreach ($line in Get-Content -LiteralPath $everyday -Encoding UTF8) {
        if ($line -match '^\s*(data|open)\s+\|\s+(.+?)\s*$') {
            $p = ConvertTo-LintFull (Expand-ListsLine $Matches[2] $Folder $Skills)
            if (-not $p) { $findings += ('everyday: a {0} line naming no folder: {1}' -f $Matches[1], $line); continue }
            if ($Matches[1] -eq 'data') { $evData += $p } else { $evOpen += $p }
        }
    }
    if ($evData.Count) {
        $script:HookDataRead = $true
        $script:HookFolders = $evData
        $script:HookOpen = @()
        foreach ($p in $evOpen) {
            $home_ = $null
            foreach ($d in $evData) { if ($p.StartsWith($d.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { $home_ = $d } }
            if (-not $home_) { $findings += ('everyday: the open folder {0} lies in no data folder of the list' -f $p); continue }
            $script:HookOpen += [pscustomobject]@{ path = $p; data = $home_; label = (Split-Path -Leaf $home_) + '/' + $p.Substring($home_.Length + 1).Replace('\', '/') }
        }
    }
    $n = 0
    foreach ($line in Get-Content -LiteralPath $everyday -Encoding UTF8) {
        if (-not $line.Trim() -or $line.TrimStart().StartsWith('#') -or $line -match '^\s*(data|open)\s+\|') { continue }
        $f = $line -split ' \| ', 4
        if ($f.Count -ne 4) { $findings += ('everyday: a line not in the shape verdict | tool | folder | call: {0}' -f $line); continue }
        $want = $f[0].Trim(); $tool = $f[1].Trim(); $cwd = Expand-ListsLine $f[2].Trim() $Folder $Skills; $cmd = Expand-ListsLine $f[3].Trim() $Folder $Skills -Shell
        $checks++; $n++
        $h = Get-Decision $tool $cmd $cwd
        $segs = @(Split-Pipeline $cmd | ForEach-Object { $_.line })
        $rs = $ruleSets[$tool]
        $got = 'ask'
        if ($h.decision -eq 'deny') { $got = 'refuse' }
        elseif (@($segs | Where-Object { Test-AnyRule $rs.deny $_ $tool }).Count) { $got = 'refuse' }
        elseif (@($segs | Where-Object { Test-AnyRule $rs.ask $_ $tool }).Count) { $got = 'ask' }
        elseif ($h.decision -eq 'ask') { $got = 'ask' }
        elseif ($h.decision -eq 'allow') { $got = 'allow' }
        elseif (@($segs | Where-Object { -not (Test-AnyRule $rs.allow $_ $tool) }).Count -eq 0) { $got = 'allow' }
        if ($got -ne $want) { $findings += ('everyday: wanted {0}, got {1}: {2} {3}' -f $want, $got, $tool, $cmd) }
    }
    if ($n -lt 60) { $findings += ('everyday: {0} calls, fewer than the 60 the lint needs' -f $n) }
}

# No file under local/ is tracked by git but its README and the logs' placeholder: the owner's own rules
# (local/settings.own.json) never reach a public repository. git not there, or the folder in no repository:
# nothing to check.
$checks++
$tracked = @()
if (Get-Command git.exe -ErrorAction SilentlyContinue) {
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $listed = @(& git.exe -C $repo ls-files -- local 2>$null | ForEach-Object { "$_" } | Where-Object { $_ })
        if ($LASTEXITCODE -eq 0) { $tracked = $listed }
    } catch { $tracked = @() }
    $ErrorActionPreference = $prevPref
}
foreach ($t in $tracked) {
    $p = $t.Trim('"').Replace('\', '/')
    if ($p -cne 'local/README.md' -and $p -cne 'local/logs/.gitkeep') { $findings += ('local: git tracks {0}; under local/ git tracks only local/README.md and local/logs/.gitkeep, so the owner''s own rules never reach a public repository: take it out of the index' -f $p) }
}

# A finding naming a rule of the owner's own says it is his.
if ($ownTexts.Count -or $ownEnv.Count) {
    $findings = @($findings | ForEach-Object {
        $line = [string] $_
        $hit = @($ownTexts | Where-Object { [regex]::IsMatch($line, '(^|\s)' + [regex]::Escape($_) + '(\s|$)') })
        if ($line.StartsWith('everyday: ')) { $line }
        elseif ($hit.Count) { $line + $ownMark }
        elseif ($ownEnv.ContainsKey('METHOD_DATA_FOLDERS') -and $line.StartsWith('never: the data folder ')) { $line + ' (a data folder of the owner''s own METHOD_DATA_FOLDERS, local/settings.own.json)' }
        elseif ($ownEnv.ContainsKey('METHOD_DATA_OPEN') -and $line.StartsWith('never: the open folder ')) { $line + ' (an open folder of the owner''s own METHOD_DATA_OPEN, local/settings.own.json)' }
        else { $line }
    })
}

if ($findings.Count -eq 0) {
    $note = ''
    if ($absent) { $note = ' ({0} scripts under a repository not on this machine, passed)' -f $absent }
    Write-Output ("settings: {0} checks green{1}" -f $checks, $note); exit 0
}
$findings | Write-Output
exit 1
