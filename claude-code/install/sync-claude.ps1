<#
.SYNOPSIS
    Installs the user-level Claude Code pieces this repo keeps: the settings (allow / ask /
    deny lists) and the skills (junctions). The repo is the source.

.DESCRIPTION
    No folder is written in it: the repository is the folder this script runs from, found from its own
    place with every junction on the way followed (claude-code/hooks/repo_root.ps1), and the lists'
    placeholders (<METHOD>, <USER_SKILLS>) are written with it and with the skills folder below
    (claude-code/lists/placeholder.ps1), so a clone in any folder installs with no line edited.
    The skills installed are the folders of claude-code/skills/ that hold a SKILL.md and a CONTRACT.md: a
    skill with its three documents.
      sync-claude.ps1                  -> ~/.claude (the settings, the skills)
      sync-claude.ps1 -To <folder>     -> that folder in place of ~/.claude (a test's, under target/):
                                          the settings and the junctions written there
      sync-claude.ps1 -Replace         -> yes to replacing a settings file that is someone's own
      sync-claude.ps1 -Preview         -> each write it would make, printed; nothing written
      sync-claude.ps1 -FailAfter <n>   -> the cases' switch: a failure forced after the n-th write
      sync-claude.ps1 -Adopt           -> the rules and the auto mode's sentences of the settings found that the
                                          lists do not hold, and the values of METHOD_DATA_FOLDERS, METHOD_DATA_OPEN,
                                          METHOD_PUSH_REPOS, METHOD_DOC_HOSTS that differ from the lists', written
                                          into the owner's own file, each named; no settings changed (with
                                          -Preview, nothing written)
      sync-claude.ps1 -Own <file>      -> that file read (and written by -Adopt) in place of the clone's
                                          local/settings.own.json: the cases' and the walk's, under target/
    The owner's own rules: local/settings.own.json of the clone (git never tracks it), merged into the lists
    before the lint (claude-code/lists/own.ps1): his allow, ask and deny entries, and his sentences of the auto
    mode's allow, soft_deny and hard_deny, after the lists' own, one never twice; his env values, the four names
    above his in place of the lists'. Each entry carried is named
    `own -> ...`, each left out `own, left out -> ...`; no own file, one line says so and the lists install alone.
    Everything is checked before the first write; a failure after it puts every file and junction back.
    The last line is `installed -> ...` or `nothing changed...`.
#>
param([string]$To = '', [switch]$Replace, [switch]$Preview, [int]$FailAfter = 0, [switch]$Adopt, [string]$Own = '')
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\hooks\repo_root.ps1')
# The script sits in claude-code/install/: the repository is two levels up.
$repo = Split-Path -Parent (Split-Path -Parent (Resolve-RealPath $PSScriptRoot))
. (Join-Path $repo 'claude-code\lists\placeholder.ps1')
. (Join-Path $repo 'claude-code\lists\own.ps1')
$ownPath = if ($Own) { [IO.Path]::GetFullPath($Own) } else { Join-Path $repo 'local\settings.own.json' }
$claude = if ($To) { [IO.Path]::GetFullPath($To).TrimEnd('\') } else { Join-Path $env:USERPROFILE '.claude' }
$skills = Join-Path $claude 'skills'
$commands = Join-Path $claude 'commands'
$settings = Join-Path $claude 'settings.json'
$backup = $settings + '.bak'
$first = $settings + '.before-method'
# The skills: every folder of the repository's claude-code/skills/ holding its SKILL.md and its contract, by name.
$names = @(Get-ChildItem -LiteralPath (Join-Path $repo 'claude-code\skills') -Directory -ErrorAction SilentlyContinue | Where-Object { (Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md')) -and (Test-Path -LiteralPath (Join-Path $_.FullName 'CONTRACT.md')) } | ForEach-Object { $_.Name.ToLowerInvariant() } | Sort-Object)
$repoFwd = $repo.Replace('\', '/')
# The keys the lists own outright: the user's own are named, never carried.
$ruleKeys = @('permissions', 'autoMode', 'hooks')

function Stop-Install([string] $Why) { Write-Output ('nothing changed: ' + $Why); exit 1 }

# --- the JSON's top-level members, as text, so the lists' file is written as it reads -------------------
# Each member: its name, where its name starts, where its value starts and ends (the end excluded).
$jsonString = New-Object regex '\G"(?:[^"\\]|\\.)*"'
function Get-TrimEnd([string] $Json, [int] $At) {
    while ($At -gt 0 -and [char]::IsWhiteSpace($Json[$At - 1])) { $At-- }
    return $At
}
function Get-JsonMembers([string] $Json) {
    $members = New-Object System.Collections.ArrayList
    $depth = 0; $expectKey = $false; $cur = $null; $i = 0
    while ($i -lt $Json.Length) {
        $c = [string] $Json[$i]
        if ($c -eq '"') {
            $m = $jsonString.Match($Json, $i)
            if (-not $m.Success) { throw 'an unclosed string' }
            if ($depth -eq 1 -and $expectKey) {
                $cur = @{ name = (ConvertFrom-JsonLiteral $m.Value); start = $i; value = -1; end = -1 }
                $expectKey = $false
            }
            $i += $m.Length
            continue
        }
        if ($c -eq ':' -and $depth -eq 1 -and $cur -and $cur.value -lt 0) {
            $j = $i + 1
            while ($j -lt $Json.Length -and [char]::IsWhiteSpace($Json[$j])) { $j++ }
            $cur.value = $j
        }
        elseif ($c -eq '{' -or $c -eq '[') { $depth++; if ($depth -eq 1) { $expectKey = $true } }
        elseif ($c -eq '}' -or $c -eq ']') {
            if ($depth -eq 1) {
                if ($cur) { $cur.end = Get-TrimEnd $Json $i; [void] $members.Add($cur) }
                return , $members
            }
            $depth--
        }
        elseif ($c -eq ',' -and $depth -eq 1) {
            if ($cur) { $cur.end = Get-TrimEnd $Json $i; [void] $members.Add($cur); $cur = $null }
            $expectKey = $true
        }
        $i++
    }
    throw 'an unclosed object'
}
function Get-Raw([string] $Json, $Member) { return $Json.Substring($Member.value, $Member.end - $Member.value) }
function Find-Member($Members, [string] $Name) { foreach ($m in $Members) { if ($m.name -ceq $Name) { return $m } }; return $null }

# --- ours or theirs -------------------------------------------------------------------------------------
# A settings file is the install's own when one of its hooks runs claude-code/hooks/one_command.ps1
# (method/hooks/ before the folders' cut): every install of this repository wrote that hook.
function Get-HookCommands($Obj) {
    $out = @()
    if (-not $Obj -or -not $Obj.hooks) { return , $out }
    foreach ($ev in @($Obj.hooks.PSObject.Properties)) {
        foreach ($entry in @($ev.Value)) {
            if (-not $entry) { continue }
            foreach ($h in @($entry.hooks)) {
                if ($h -and $h.command) { $out += [pscustomobject] @{ event = $ev.Name; matcher = [string] $entry.matcher; command = [string] $h.command } }
            }
        }
    }
    return , $out
}
function Test-Ours($Obj) {
    foreach ($h in (Get-HookCommands $Obj)) { if ($h.command -match '(?i)[\\/](method|claude-code)[\\/]hooks[\\/]one_command\.ps1\b') { return $true } }
    return $false
}
function Get-Rules($Obj, [string] $List) {
    if (-not $Obj -or -not $Obj.permissions) { return , @() }
    return , @($Obj.permissions.$List | Where-Object { $_ -ne $null } | ForEach-Object { [string] $_ })
}
# A pointer command of ours, by what it holds: the front matter, then `Read <the repository's command> and follow it exactly.`
function Test-OurPointer([string] $Text, [string] $Name) {
    $t = $Text.TrimStart([char] 0xFEFF).Replace("`r`n", "`n").Trim()
    $pattern = '^---\ndescription: [^\n]*\n---\nRead `[^`\n]+[\\/]\.claude[\\/]commands[\\/]' + [regex]::Escape($Name) + '\.md` and follow it exactly\.(?: That file is\nthe source; this one only points to it so `/open` works from every folder on this machine\.)?$'
    return [regex]::IsMatch($t, $pattern)
}
function Read-Object([string] $Text) {
    try {
        $o = $Text | ConvertFrom-Json
        if ($o -is [System.Management.Automation.PSCustomObject]) { return $o }
    } catch { }
    return $null
}

$listsFile = Join-Path $repo 'claude-code\lists\settings.user.json'
$lintScript = Join-Path $repo 'claude-code\lists\check-settings.ps1'

# --- -Adopt: the rules of the settings found written into the owner's own file; no settings changed --------
if ($Adopt) {
    $verb = if ($Preview) { 'would adopt' } else { 'adopted' }
    if (-not (Test-Path -LiteralPath $settings -PathType Leaf)) { Write-Output ('nothing adopted: no settings file at ' + $settings); exit 0 }
    $foundA = Read-Object ([IO.File]::ReadAllText($settings))
    if (-not $foundA) { Write-Output ('nothing adopted: ' + $settings + ' is not a JSON object this install reads'); exit 1 }
    $ownA = Read-OwnSettings $ownPath
    if ($ownA.state -eq 'bad') { Write-Output ('nothing adopted: the own file ' + $ownPath + ' is not valid JSON (' + $ownA.why + '); mend it first'); exit 1 }
    $listsA = $null
    try { $listsA = (Expand-ListsJson ([IO.File]::ReadAllText($listsFile)) $repo $skills) | ConvertFrom-Json } catch { $listsA = $null }
    if (-not $listsA) { Write-Output 'nothing adopted: claude-code/lists/settings.user.json is not valid JSON'; exit 1 }
    $ownEntriesA = if ($ownA.state -eq 'ok') { Get-OwnEntries $ownA.obj } else { @{ rules = @{ allow = @(); ask = @(); deny = @() }; auto = @{ allow = @(); soft_deny = @(); hard_deny = @() }; env = @(); left = @() } }
    Write-Output ('adopt: from ' + $settings + ' into ' + $ownPath)
    $rulesA = @()
    $envA = @()
    $already = 0
    $permsA = if ($foundA.permissions -is [System.Management.Automation.PSCustomObject]) { $foundA.permissions } else { $null }
    foreach ($list in 'allow', 'ask', 'deny') {
        if (-not $permsA -or -not $permsA.PSObject.Properties[$list]) { continue }
        $mine = Get-Rules $listsA $list
        $his = @(@($ownEntriesA.rules[$list]) | ForEach-Object { Expand-OwnText $_ $repo $skills })
        $taken = @()
        foreach ($e in @($permsA.PSObject.Properties[$list].Value)) {
            if ($e -isnot [string]) { Write-Output ('  not adopted, not a text -> {0}: {1}' -f $list, (Get-OwnShort (ConvertTo-Json -InputObject $e -Compress -Depth 10))); continue }
            if ($mine -ccontains $e -or $taken -ccontains $e) { continue }
            if ($his -ccontains $e) { $already++; continue }
            $taken += $e
            $rulesA += @{ list = $list; text = $e }
        }
    }
    if ($permsA) {
        foreach ($p in @($permsA.PSObject.Properties | Where-Object { @('allow', 'ask', 'deny') -cnotcontains $_.Name })) {
            Write-Output ('  not adopted, a permissions entry the own file does not hold -> {0}: {1}' -f $p.Name, (Get-OwnShort (ConvertTo-Json -InputObject $p.Value -Compress -Depth 10)))
        }
    }
    # The sentences for the auto mode the lists do not hold, as the rules are; any other key of the auto mode named.
    $autoA = if ($foundA.autoMode -is [System.Management.Automation.PSCustomObject]) { $foundA.autoMode } else { $null }
    foreach ($list in $OwnAutoLists) {
        if (-not $autoA -or -not $autoA.PSObject.Properties[$list]) { continue }
        $name = 'autoMode.' + $list
        $mine = @()
        if ($listsA.autoMode -and $listsA.autoMode.PSObject.Properties[$list]) { $mine = @($listsA.autoMode.$list | Where-Object { $null -ne $_ } | ForEach-Object { [string] $_ }) }
        $his = @(@($ownEntriesA.auto[$list]) | ForEach-Object { Expand-OwnText $_ $repo $skills })
        $taken = @()
        foreach ($e in @($autoA.PSObject.Properties[$list].Value)) {
            if ($e -isnot [string]) { Write-Output ('  not adopted, not a text -> {0}: {1}' -f $name, (Get-OwnShort (ConvertTo-Json -InputObject $e -Compress -Depth 10))); continue }
            if ($mine -ccontains $e -or $taken -ccontains $e) { continue }
            if ($his -ccontains $e) { $already++; continue }
            $taken += $e
            $rulesA += @{ list = $name; text = $e }
        }
    }
    if ($autoA) {
        foreach ($p in @($autoA.PSObject.Properties | Where-Object { $OwnAutoLists -cnotcontains $_.Name })) {
            Write-Output ('  not adopted, an auto mode entry the own file does not hold -> {0}: {1}' -f $p.Name, (Get-OwnShort (ConvertTo-Json -InputObject $p.Value -Compress -Depth 10)))
        }
    }
    foreach ($name in $OwnEnvNames) {
        $fp = if ($foundA.env -is [System.Management.Automation.PSCustomObject]) { $foundA.env.PSObject.Properties[$name] } else { $null }
        if (-not $fp -or $fp.Value -isnot [string]) { continue }
        $lp = if ($listsA.env) { $listsA.env.PSObject.Properties[$name] } else { $null }
        if ($lp -and ([string] $lp.Value) -ceq $fp.Value) { continue }
        $hisE = @(@($ownEntriesA.env) | Where-Object { $_.name -eq $name })
        if ($hisE.Count) {
            if ((Expand-OwnText $hisE[0].value $repo $skills) -ceq $fp.Value) { $already++ }
            else { Write-Output ('  not adopted, the own file names it already -> env: {0} = {1}' -f $name, $fp.Value) }
            continue
        }
        $envA += @{ name = $name; value = [string] $fp.Value }
    }
    $count = $rulesA.Count + $envA.Count
    $inOwn = if ($already) { (' ({0} already in the own file)' -f $already) } else { '' }
    if (-not $count) { Write-Output ('nothing adopted: every rule found is in the lists or the own file already' + $inOwn); exit 0 }
    try { $newOwn = Add-OwnEntries $ownA.text $rulesA $envA }
    catch { Write-Output ('nothing adopted: the own file ' + $ownPath + ' cannot take them (' + $_.Exception.Message + '); mend it first'); exit 1 }
    # The lint on the lists with the own file as it would stand: an entry it refuses is adopted all the same, named so.
    $lintA = @(& $lintScript -Folder $repo -Skills $skills -OwnText $newOwn | ForEach-Object { [string] $_ })
    $lintCode = $LASTEXITCODE
    $findingsA = @($lintA | Where-Object { $_ -notmatch '^settings: \d+ checks green' })
    $named = @()
    foreach ($r in $rulesA) {
        $why = @($findingsA | Where-Object { [regex]::IsMatch($_, '(^|[\s,])' + [regex]::Escape($r.text) + '($|[\s,)])') })
        $named += $why
        $note = if ($why.Count) { ' (the lint would refuse it: ' + $why[0] + ')' } else { '' }
        # A sentence named cut at eighty characters, as the install names it.
        $shown = if ($r.list.StartsWith('autoMode.')) { Get-OwnShort $r.text } else { $r.text }
        Write-Output ('{0} -> {1}: {2}{3}' -f $verb, $r.list, $shown, $note)
    }
    foreach ($e in $envA) { Write-Output ('{0} -> env: {1} = {2}' -f $verb, $e.name, $e.value) }
    foreach ($l in @($findingsA | Where-Object { $named -notcontains $_ })) { Write-Output ('  the lint, on the own file as it would stand -> ' + $l) }
    if ($already) { Write-Output ('  already in the own file: {0}' -f $already) }
    if ($Preview) { Write-Output ('nothing changed (preview): {0} entries would be adopted into {1}' -f $count, $ownPath); exit 0 }
    $ownDir = Split-Path -Parent $ownPath
    if (-not [IO.Directory]::Exists($ownDir)) { [void] [IO.Directory]::CreateDirectory($ownDir) }
    [IO.File]::WriteAllText($ownPath, $newOwn, (New-Object System.Text.UTF8Encoding $false))
    $mend = if ($lintCode -ne 0) { '; the lint refuses some of it, named above: mend those entries before the install' } else { '' }
    Write-Output ('adopted -> {0} ({1} entries); no settings changed: the install is another run{2}' -f $ownPath, $count, $mend)
    exit 0
}

# --- 1. the owner's own file, then the lint ---------------------------------------------------------------
# His entries merged into the lists before the lint, each named; no own file, one line, the lists alone.
$ownRead = Read-OwnSettings $ownPath
$ownMerged = $null
if ($ownRead.state -eq 'none') { Write-Output ('own: none, no file ' + $ownPath + ' (the lists install alone)') }
elseif ($ownRead.state -eq 'bad') {
    Write-Output ('own: ' + $ownPath + ' is not valid JSON (' + $ownRead.why + ')')
    Stop-Install 'the own file does not parse; mend it, or move it out of the way to install the lists alone'
}
else {
    try { $ownMerged = Merge-OwnSettings (Expand-ListsJson ([IO.File]::ReadAllText($listsFile)) $repo $skills) (Get-OwnEntries $ownRead.obj) $repo $skills } catch { $ownMerged = $null }
    if ($ownMerged) {
        # A rule's line cut at eighty characters; a sentence's line holds the sentence already cut at eighty.
        foreach ($c in $ownMerged.carried) { if ($c.StartsWith('autoMode.')) { Write-Output ('own -> ' + $c) } else { Write-Output ('own -> ' + (Get-OwnShort $c)) } }
        if (-not @($ownMerged.carried).Count) { Write-Output ('own: ' + $ownPath + ', nothing of it carried') }
        foreach ($l in $ownMerged.left) { Write-Output ('own, left out -> ' + $l) }
    }
}
# Inside the script so no shell call has to validate anything; it lints the file as it is written here:
# the same folders, the same placeholders, the own file merged as below.
if ($ownRead.state -eq 'ok') {
    & $lintScript -Folder $repo -Skills $skills -OwnText $ownRead.text
    if ($LASTEXITCODE -ne 0) { Stop-Install ('claude-code/lists/settings.user.json with the own rules of ' + $ownPath + ' failed claude-code/lists/check-settings.ps1') }
    if (-not $ownMerged) { Stop-Install ('the own rules of ' + $ownPath + ' could not be merged into the lists') }
}
else {
    & $lintScript -Folder $repo -Skills $skills
    if ($LASTEXITCODE -ne 0) { Stop-Install 'claude-code/lists/settings.user.json failed claude-code/lists/check-settings.ps1' }
}

$text = Expand-ListsJson ([IO.File]::ReadAllText($listsFile)) $repo $skills
if ($ownMerged) { $text = $ownMerged.text }
$newObj = $text | ConvertFrom-Json
$listsMembers = Get-JsonMembers $text
$stops = @()

# --- 2. the settings file found -------------------------------------------------------------------------
$foundBytes = $null; $foundText = $null; $foundObj = $null; $foundMembers = $null; $theirs = $false
if (Test-Path -LiteralPath $settings -PathType Leaf) {
    $foundBytes = [IO.File]::ReadAllBytes($settings)
    $foundText = [IO.File]::ReadAllText($settings)
    $foundObj = Read-Object $foundText
    if ($foundObj) { try { $foundMembers = Get-JsonMembers $foundText } catch { $foundObj = $null } }
    $theirs = -not (Test-Ours $foundObj)
}
$keepFirst = $theirs -and -not (Test-Path -LiteralPath $first)

# The user's keys: those of the file found when it is theirs, else those of the first copy kept earlier.
$userNames = @()
if ($theirs -and $foundMembers) { $userNames = @($foundMembers | ForEach-Object { $_.name }) }
elseif (Test-Path -LiteralPath $first -PathType Leaf) {
    $firstText = [IO.File]::ReadAllText($first)
    if (Read-Object $firstText) { try { $userNames = @(Get-JsonMembers $firstText | ForEach-Object { $_.name }) } catch { } }
}

# What is carried: every top-level key of the file found but the rules' keys; a key the lists hold too
# keeps the found value when it is the user's, else the lists' value; in env, the lists' names are the
# install's own values and every other name is carried.
$edits = @()       # @{ at; len; text }, applied from the end
$adds = @()
$carried = @()
if ($foundMembers) {
    foreach ($m in $foundMembers) {
        if ($ruleKeys -ccontains $m.name) { continue }
        if ($m.name -ceq 'disableAllHooks' -and ($foundObj.disableAllHooks -is [bool]) -and $foundObj.disableAllHooks) { continue }
        $raw = Get-Raw $foundText $m
        $ours = Find-Member $listsMembers $m.name
        if (-not $ours) {
            $adds += ('"{0}": {1}' -f $m.name.Replace('\', '\\').Replace('"', '\"'), $raw)
            $carried += $m.name
            continue
        }
        if ($m.name -ceq 'env' -and ([string] $raw).StartsWith('{') -and ([string] (Get-Raw $text $ours)).StartsWith('{')) {
            $listsEnvText = Get-Raw $text $ours
            $listsEnv = Get-JsonMembers $listsEnvText
            $foundEnv = Get-JsonMembers $raw
            $theirsOnly = @($foundEnv | Where-Object { -not (Find-Member $listsEnv $_.name) })
            if (-not $theirsOnly.Count) { continue }
            $parts = @($listsEnv | ForEach-Object { $listsEnvText.Substring($_.start, $_.end - $_.start) })
            $parts += @($theirsOnly | ForEach-Object { $raw.Substring($_.start, $_.end - $_.start) })
            $edits += @{ at = $ours.value; len = $ours.end - $ours.value; text = ('{ ' + ($parts -join ', ') + ' }') }
            $carried += ('env (' + (@($theirsOnly | ForEach-Object { $_.name }) -join ', ') + ')')
            continue
        }
        if ($userNames -ccontains $m.name) {
            $edits += @{ at = $ours.value; len = $ours.end - $ours.value; text = $raw }
            $carried += $m.name
        }
    }
}
if ($adds.Count) {
    $nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $last = $listsMembers[$listsMembers.Count - 1]
    $edits += @{ at = $last.end; len = 0; text = (@($adds | ForEach-Object { ',' + $nl + '  ' + $_ }) -join '') }
}
$newText = $text
foreach ($e in @($edits | Sort-Object { $_.at } -Descending)) { $newText = $newText.Substring(0, $e.at) + $e.text + $newText.Substring($e.at + $e.len) }

# The user's own rules and hooks, not carried: each named.
$ownLines = @()
# A permissions entry's value as one short text.
function Get-Short($Value) {
    $t = if ($Value -is [string]) { $Value } else { ConvertTo-Json -InputObject $Value -Depth 20 -Compress }
    if ($null -eq $t) { $t = 'null' }
    if ($t.Length -gt 80) { $t = $t.Substring(0, 77) + '...' }
    return $t
}
$otherPerms = @()
if ($foundObj -and $foundObj.permissions -is [System.Management.Automation.PSCustomObject]) {
    $otherPerms = @($foundObj.permissions.PSObject.Properties | Where-Object { @('allow', 'ask', 'deny') -cnotcontains $_.Name })
}
if ($foundObj) {
    # A key that switches the layer off is never carried: every hook would stop.
    if (($foundObj.disableAllHooks -is [bool]) -and $foundObj.disableAllHooks) {
        $ownLines += '  not carried, a key that switches the hooks off -> disableAllHooks: true (every hook of the layer would stop running)'
    }
    # An entry the lists write with the same value is the install's own, not the user's.
    foreach ($p in $otherPerms) {
        $listed = $newObj.permissions.PSObject.Properties[$p.Name]
        if ($listed -and (ConvertTo-Json -InputObject $listed.Value -Depth 20 -Compress) -ceq (ConvertTo-Json -InputObject $p.Value -Depth 20 -Compress)) { continue }
        $ownLines += ('  not carried, a permissions entry of its own -> {0}: {1}' -f $p.Name, (Get-Short $p.Value))
    }
    foreach ($list in 'allow', 'ask', 'deny') {
        $mine = Get-Rules $newObj $list
        foreach ($r in (Get-Rules $foundObj $list)) { if ($mine -cnotcontains $r) { $ownLines += ('  not carried, a rule of its own -> {0}: {1}' -f $list, $r) } }
    }
    $mineHooks = @()
    foreach ($h in (Get-HookCommands $newObj)) { $mineHooks += ($h.event + '|' + $h.command) }
    foreach ($h in (Get-HookCommands $foundObj)) {
        if ($mineHooks -cnotcontains ($h.event + '|' + $h.command)) {
            $on = if ($h.matcher) { ' (' + $h.matcher + ')' } else { '' }
            $ownLines += ('  not carried, a hook of its own -> {0}{1}: {2}' -f $h.event, $on, $h.command)
        }
    }
}
$keptIn = if ($theirs -or (Test-Path -LiteralPath $first)) { $first } else { $backup }

if ($theirs) {
    Write-Output ("the settings file is someone's own -> " + $settings)
    if (-not $foundObj) { Write-Output '  found: not a JSON object this install reads; none of it is carried' }
    else {
        $a = (Get-Rules $foundObj 'allow').Count; $k = (Get-Rules $foundObj 'ask').Count; $d = (Get-Rules $foundObj 'deny').Count
        $others = @($foundMembers | ForEach-Object { $_.name } | Where-Object { $_ -cne 'permissions' -and $_ -cne 'hooks' })
        $o = if ($others.Count) { $others -join ', ' } else { 'none' }
        $pe = if ($otherPerms.Count) { ', other permissions entries: ' + (@($otherPerms | ForEach-Object { $_.Name }) -join ', ') } else { '' }
        Write-Output ('  found: {0} rules ({1} allow, {2} ask, {3} deny), {4} hooks, other keys: {5}{6}' -f ($a + $k + $d), $a, $k, $d, (Get-HookCommands $foundObj).Count, $o, $pe)
    }
    $c = if ($carried.Count) { 'carry ' + ($carried -join ', ') + ' as they are, ' } else { '' }
    $f = if ($keepFirst) { 'keep it as ' + $first + ', ' } else { 'back it up as ' + $backup + ', ' }
    $doing = if ($Replace -and -not $Preview) { '  doing (-Replace): ' } else { '  would do: ' }
    $named = if ($ownLines.Count) { ' (its own named below)' } else { '' }
    Write-Output ($doing + $f + $c + 'put the lists'' rules and hooks in place of its own' + $named)
    if (-not $Replace) { $stops += "the settings file is someone's own; run again with -Replace to replace it (-Preview shows each write first)" }
}
$ownLines | ForEach-Object { Write-Output $_ }
if ($ownLines.Count) { Write-Output ('  they stay readable in ' + $keptIn) }

# --- 3. each junction's place, each old command ---------------------------------------------------------
$there = @{}
if ([IO.Directory]::Exists($skills)) { foreach ($e in @(Get-ChildItem -LiteralPath $skills -Force)) { $there[$e.Name.ToLowerInvariant()] = $e } }
elseif (Test-Path -LiteralPath $skills) { $stops += ('the skills folder ' + $skills + ' is a file') }
$junctions = @()
foreach ($name in $names) {
    $link = Join-Path $skills $name
    $e = $there[$name]
    $old = $null
    if ($e) {
        if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            $old = (@($e.Target | Where-Object { $_ })[0]) -replace '^\\\\\?\\', ''
            if ($old -notmatch ('(?i)[\\/](\.claude|claude-code)[\\/]skills[\\/]' + [regex]::Escape($name) + '[\\/]?$')) {
                Write-Output ('refused -> {0}: a link of its own to {1}, under the skill''s name /{2}; move or rename it, then run again' -f $link, $old, $name)
                $stops += 'a skill''s place is taken, named above'
            }
        }
        else {
            $what = if ($e.PSIsContainer) { 'a folder' } else { 'a file' }
            Write-Output ('refused -> {0}: {1} of its own under the skill''s name /{2}; move or rename it, then run again' -f $link, $what, $name)
            $stops += 'a skill''s place is taken, named above'
        }
    }
    $junctions += @{ name = $name; link = $link; old = $old; target = (Join-Path $repo ('claude-code\skills\' + $name)) }
}
$pointers = @()
foreach ($name in $names) {
    $cmd = Join-Path $commands ($name + '.md')
    if (-not (Test-Path -LiteralPath $cmd -PathType Leaf)) { continue }
    if (Test-OurPointer ([IO.File]::ReadAllText($cmd)) $name) { $pointers += $cmd }
    else { Write-Output ('kept, a command of its own -> {0} (the skill /{1} is installed beside it)' -f $cmd, $name) }
}
$stops = @($stops | Select-Object -Unique)

# --- the preview ----------------------------------------------------------------------------------------
if ($Preview) {
    if (-not [IO.Directory]::Exists($claude)) { Write-Output ('would create the folder -> ' + $claude) }
    if ($foundBytes) { Write-Output ('would back up -> ' + $backup) }
    if ($keepFirst) { Write-Output ('would keep the first copy -> ' + $first) }
    if ($carried.Count) { Write-Output ('would carry -> ' + ($carried -join ', ')) }
    $verb = if ($foundBytes) { 'replace' } else { 'write' }
    Write-Output ('would {0} -> {1} (the repository: {2})' -f $verb, $settings, $repoFwd)
    if (-not [IO.Directory]::Exists($skills)) { Write-Output ('would create the folder -> ' + $skills) }
    foreach ($j in $junctions) {
        if ($j.old) { Write-Output ('would replace the junction -> {0} (to {1}, it points to {2})' -f $j.link, $j.target, $j.old) }
        else { Write-Output ('would make the junction -> {0} (to {1})' -f $j.link, $j.target) }
    }
    foreach ($p in $pointers) { Write-Output ('would remove the old pointer -> ' + $p) }
    foreach ($s in $stops) { Write-Output ('first: ' + $s) }
    Write-Output 'nothing changed (preview)'
    exit 0
}
if ($stops.Count) { Stop-Install ($stops -join '; ') }

# --- 4. the writes, each one undone on a failure --------------------------------------------------------
$undo = New-Object System.Collections.ArrayList
$script:writes = 0
function Step {
    $script:writes++
    if ($FailAfter -gt 0 -and $script:writes -ge $FailAfter) { throw ('a failure forced after write {0} (-FailAfter)' -f $script:writes) }
}
function Save-File([string] $Path) {
    $bytes = if (Test-Path -LiteralPath $Path -PathType Leaf) { [IO.File]::ReadAllBytes($Path) } else { $null }
    [void] $undo.Add(@{ kind = 'file'; path = $Path; bytes = $bytes })
}
function Remove-Link([string] $Path) {
    $i = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($i -and ($i.Attributes -band [IO.FileAttributes]::ReparsePoint)) { [IO.Directory]::Delete($Path, $false) }
}
try {
    if (-not [IO.Directory]::Exists($claude)) {
        [void] $undo.Add(@{ kind = 'dir'; path = $claude })
        [void] [IO.Directory]::CreateDirectory($claude)
        Step
    }
    if ($foundBytes) {
        Save-File $backup
        [IO.File]::WriteAllBytes($backup, $foundBytes)
        Write-Output ('backed up -> ' + $backup)
        Step
    }
    if ($keepFirst) {
        Save-File $first
        [IO.File]::WriteAllBytes($first, $foundBytes)
        Write-Output ('first copy -> ' + $first + ' (the settings found, kept as they were; no later run touches it)')
        Step
    }
    Save-File $settings
    [IO.File]::WriteAllText($settings, $newText, (New-Object System.Text.UTF8Encoding $false))
    if ($carried.Count) { Write-Output ('carried -> ' + ($carried -join ', ')) }
    Step
    if (-not [IO.Directory]::Exists($skills)) {
        [void] $undo.Add(@{ kind = 'dir'; path = $skills })
        [void] [IO.Directory]::CreateDirectory($skills)
        Step
    }
    foreach ($j in $junctions) {
        [void] $undo.Add(@{ kind = 'junction'; path = $j.link; target = $j.old })
        if ($j.old) { Remove-Link $j.link; Step }
        New-Item -ItemType Junction -Path $j.link -Target $j.target | Out-Null
        Write-Output ('junction -> ' + $j.link)
        Step
    }
    foreach ($p in $pointers) {
        Save-File $p
        Remove-Item -LiteralPath $p
        Write-Output ('removed the old pointer -> ' + $p)
        Step
    }
}
catch {
    Write-Output ('failed: ' + $_.Exception.Message)
    $left = @()
    for ($n = $undo.Count - 1; $n -ge 0; $n--) {
        $u = $undo[$n]
        try {
            if ($u.kind -eq 'file') {
                if ($null -eq $u.bytes) { if (Test-Path -LiteralPath $u.path) { Remove-Item -LiteralPath $u.path -Force } }
                else { [IO.File]::WriteAllBytes($u.path, $u.bytes) }
            }
            elseif ($u.kind -eq 'junction') {
                Remove-Link $u.path
                if ($u.target) { New-Item -ItemType Junction -Path $u.path -Target $u.target | Out-Null }
            }
            elseif ($u.kind -eq 'dir') { if ([IO.Directory]::Exists($u.path)) { [IO.Directory]::Delete($u.path, $false) } }
            Write-Output ('put back -> ' + $u.path)
        }
        catch { $left += $u.path; Write-Output ('NOT put back -> {0}: {1}' -f $u.path, $_.Exception.Message) }
    }
    if ($left.Count) { Write-Output ('half-done: {0} places not put back, named above' -f $left.Count); exit 1 }
    Stop-Install 'the install failed after its first write; every file and junction is back as it was'
}

Write-Output ('installed -> {0} (the repository: {1})' -f $settings, $repoFwd)
exit 0
