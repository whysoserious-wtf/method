<#
.SYNOPSIS
    The owner's data folders, named once, in the lists: dot-sourced, it defines Get-DataFolders and
    Test-DataFolder. Read by the asks hook and grant.ps1 beside it, and by the settings lint. It also
    defines Get-ListedScripts and Test-ListedScript, the scripts the lists' allow rules run without
    asking, read by the edit guard and the shell hook (at the end of this file), and Test-BuilderCall
    with $BuilderSentence, whose call it is and what a builder reads when a prompt is refused to it
    (hooks CONTRACT C-5.11), read by the three hooks.

.DESCRIPTION
    The data folders are `env.METHOD_DATA_FOLDERS` of the repository's claude-code/lists/settings.user.json:
    folders separated by `;`, `<METHOD>` read as the repository's folder; the owner's own file
    (local/settings.own.json, Get-OwnEnvValue) naming METHOD_DATA_FOLDERS, its value in place of the lists'. A data
    folder holds the owner's own data, not code: a call naming one is never granted and prompts every time.
    Get-DataFolders <repo>: the folders, full paths with backslashes, an empty list when the value is empty;
    $null when the lists are missing or unreadable or the value is absent, so a caller takes the safe side.
    Test-DataFolder <text> <folders>: true when the text names one of the folders, by its path (either slash,
    the Git Bash form /c/...) or by its folder's name, capitals ignored. No folder name is written in a
    pattern here: each is escaped from the value when the text is read.

.EXAMPLE
    . (Join-Path $PSScriptRoot 'data_folders.ps1')
    $folders = Get-DataFolders $repo
    if (Test-DataFolder 'Get-Content C:/x/data/notes.md' $folders) { 'never' }

.NOTES
    Windows PowerShell 5.1. Reads only. The source stays ASCII.
#>

# -- The owner's own file (hooks CONTRACT C-5.14) ------------------------------------------------------
# local/settings.own.json of the repository: the owner's own rules, which git never tracks. Where a hook reads
# METHOD_DATA_FOLDERS, METHOD_PUSH_REPOS or METHOD_DOC_HOSTS, the own file's value comes first when the file names
# it, else the lists'. Get-OwnEnvValue <repo> <name>: { value } when the file is there, reads as JSON and holds
# that name with a text; $null otherwise (no file, a file that cannot be read, the name absent), so the caller
# reads the lists as before. Get-OwnRuleWords <repo>: the words its allow rules name (Get-RuleWords below); an
# empty list with no own file, $null when it cannot be read.
function Get-OwnEnvValue([string] $Repo, [string] $Name) {
    try {
        if (-not $Repo) { return $null }
        $f = Join-Path $Repo 'local\settings.own.json'
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { return $null }
        $s = [IO.File]::ReadAllText($f).TrimStart([char] 0xFEFF) | ConvertFrom-Json
        if ($s -isnot [System.Management.Automation.PSCustomObject]) { return $null }
        if ($s.env -isnot [System.Management.Automation.PSCustomObject]) { return $null }
        $p = $s.env.PSObject.Properties[$Name]
        if (-not $p -or $p.Value -isnot [string]) { return $null }
        return [pscustomobject] @{ value = [string] $p.Value }
    } catch { return $null }
}
function Get-OwnRuleWords([string] $Repo) {
    if (-not $Repo) { return , @() }
    $f = Join-Path $Repo 'local\settings.own.json'
    if (-not (Test-Path -LiteralPath $f)) { return , @() }
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { return $null }
    $w = Get-RuleWords $f
    if ($null -eq $w) { return $null }
    return , $w
}

function Get-DataFolders([string] $Repo) {
    try {
        if (-not $Repo) { return $null }
        $f = Join-Path $Repo 'claude-code\lists\settings.user.json'
        if (-not (Test-Path -LiteralPath $f)) { return $null }
        $s = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json
        $own = Get-OwnEnvValue $Repo 'METHOD_DATA_FOLDERS'
        if ($own) { $raw = $own.value }
        else {
            if (-not $s.env) { return $null }
            $names = @($s.env.PSObject.Properties.Name)
            if ($names -contains 'METHOD_DATA_FOLDERS') { $raw = [string] $s.env.METHOD_DATA_FOLDERS }
            else { return $null }
        }
        $v = $raw.Replace('<METHOD>', $Repo.Replace('\', '/'))
        $out = @()
        foreach ($one in ($v -split ';')) {
            $one = $one.Trim()
            if (-not $one) { continue }
            if ($one -match '^/([A-Za-z])(/.*)?$') { $one = $Matches[1] + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
            $out += [IO.Path]::GetFullPath($one.Replace('/', '\')).TrimEnd('\')
        }
        return , $out
    } catch { return $null }
}

function Test-DataFolder([string] $Text, $Folders) {
    if (-not $Text -or -not $Folders) { return $false }
    foreach ($d in @($Folders)) {
        $fwd = $d.Replace('\', '/')
        $forms = @($d, $fwd, (Split-Path -Leaf $d))
        if ($fwd -match '^([A-Za-z]):(/.*)$') { $forms += ('/' + $Matches[1].ToLowerInvariant() + $Matches[2]) }
        foreach ($form in $forms) {
            if ($form -and $Text.IndexOf($form, [StringComparison]::OrdinalIgnoreCase) -ge 0) { return $true }
        }
    }
    return $false
}

# -- The scripts the lists let run without asking (hooks CONTRACT C-4.8, C-6.12) ------------------
# The files an allow rule of the lists names: in every `Bash(...)` or `PowerShell(...)` rule of
# `permissions.allow`, each word ending with a script's extension, and the rule's program when it is
# given by its path (its first word holding a slash), its quotes off,
# `<METHOD>` the repository's folder, `<USER_SKILLS>` the user-level skills folder. The lists read: the
# repository's claude-code/lists/settings.user.json (the user-level lists the install writes), the owner's own
# local/settings.own.json beside them when it is there (unreadable: every script file asked), and the
# .claude/settings.json and .claude/settings.local.json of every repository above the places given (a
# folder holding a .git or a status.yaml, the home folder never). An absolute word names that file; a
# relative one any file whose path ends with it (from the repository's own settings, also the file under
# that repository). A word holding a wildcard and ending with a script's extension is a pattern.
# Get-ListedScripts <repo> <places>: an object { ok; exact; globs; tails }, ok false when a list cannot be
# read (the user-level one missing or not JSON, a repository's one present and not JSON), so a caller asks
# for every script file. Test-ListedScript <full> <listed>: true when the file is one of them, or, the
# lists unreadable, when it is a script file (Test-ScriptFile: its extension).
$ScriptExtensions = @('.ps1', '.psm1', '.psd1', '.sh', '.bash', '.bat', '.cmd', '.py', '.js', '.mjs', '.cjs', '.rb', '.pl')
function Test-ScriptFile([string] $Full) {
    # By the text, not [IO.Path]: a word of a rule may hold a placeholder's `<` and `>`.
    if ($Full -notmatch '(\.[A-Za-z0-9]+)$') { return $false }
    return [bool] ($ScriptExtensions -contains $Matches[1].ToLowerInvariant())
}
# The words of a rule's body, double and single quotes taken off.
function Split-RuleWords([string] $Body) {
    $out = @()
    foreach ($m in [regex]::Matches($Body, '"[^"]*"|''[^'']*''|\S+')) { $out += $m.Value.Trim('"', "'") }
    return $out
}
function ConvertTo-ListedPath([string] $Word, [string] $Repo) {
    $w = $Word
    if ($Repo) { $w = $w.Replace('<METHOD>', $Repo.Replace('\', '/')) }
    $homeDir = if ($env:USERPROFILE) { $env:USERPROFILE.TrimEnd('\') } else { [Environment]::GetFolderPath('UserProfile') }
    $w = $w.Replace('<USER_SKILLS>', (Join-Path $homeDir '.claude\skills').Replace('\', '/'))
    if ($w -match '^/([A-Za-z])(/.*)?$') { $w = $Matches[1] + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
    if ($w -match '^~(?=[\\/]|$)') { $w = $homeDir + $w.Substring(1) }
    return $w.Replace('/', '\')
}
# One settings file's allow rules, as the words they name; $null when the file cannot be read.
function Get-RuleWords([string] $File) {
    try {
        $s = Get-Content -LiteralPath $File -Raw -Encoding UTF8 | ConvertFrom-Json
        $words = @()
        if (-not $s -or -not $s.permissions -or -not $s.permissions.allow) { return , $words }
        foreach ($rule in @($s.permissions.allow)) {
            if ([string] $rule -notmatch '^(Bash|PowerShell)\((.*)\)$') { continue }
            $first = $true
            foreach ($w in @(Split-RuleWords $Matches[2])) {
                $program = $first
                $first = $false
                if (-not $w -or $w -eq '*') { continue }
                $isScript = Test-ScriptFile $w.TrimEnd('*')
                if ($w.IndexOfAny([char[]]'*?') -ge 0) { if ($isScript) { $words += $w }; continue }
                # A script by its extension, or the rule's program itself given by its path.
                if ($isScript -or ($program -and $w -match '[\\/]')) { $words += $w }
            }
        }
        return , $words
    } catch { return $null }
}
function Get-ListedScripts([string] $Repo, [string[]] $Places) {
    $listed = [pscustomobject]@{ ok = $true; exact = (New-Object System.Collections.ArrayList); globs = (New-Object System.Collections.ArrayList); tails = (New-Object System.Collections.ArrayList) }
    $add = {
        param($w, $root)
        $p = ConvertTo-ListedPath $w $Repo
        if ($p.IndexOfAny([char[]]'*?') -ge 0) {
            if (-not [IO.Path]::IsPathRooted($p)) { [void] $listed.globs.Add('*\' + $p.TrimStart('.', '\')) ; if ($root) { [void] $listed.globs.Add((Join-Path $root $p)) } }
            else { [void] $listed.globs.Add($p) }
            return
        }
        if ([IO.Path]::IsPathRooted($p)) {
            try { [void] $listed.exact.Add([IO.Path]::GetFullPath($p).TrimEnd('\')) } catch { }
            return
        }
        $tail = $p
        while ($tail.StartsWith('.\')) { $tail = $tail.Substring(2) }
        $tail = $tail.TrimStart('\')
        if ($tail) { [void] $listed.tails.Add('\' + $tail) }
        if ($root) { try { [void] $listed.exact.Add([IO.Path]::GetFullPath((Join-Path $root $p)).TrimEnd('\')) } catch { } }
    }
    # The user-level lists: missing or unreadable, the safe side.
    $user = if ($Repo) { Join-Path $Repo 'claude-code\lists\settings.user.json' } else { '' }
    $words = $null
    if ($user -and (Test-Path -LiteralPath $user -PathType Leaf)) { $words = Get-RuleWords $user }
    if ($null -eq $words) { $listed.ok = $false } else { foreach ($w in $words) { & $add $w '' } }
    # The owner's own allow rules (local/settings.own.json, which the install merges into the user-level lists):
    # none, nothing more; a file that cannot be read, the safe side, every script file asked.
    $ownWords = if ($Repo) { Get-OwnRuleWords $Repo } else { @() }
    if ($null -eq $ownWords) { $listed.ok = $false } else { foreach ($w in @($ownWords)) { & $add $w '' } }
    # The repositories' own settings, above each place.
    $homeDir = if ($env:USERPROFILE) { $env:USERPROFILE.TrimEnd('\') } else { [Environment]::GetFolderPath('UserProfile') }
    $seen = @{}
    foreach ($place in @($Places)) {
        if (-not $place) { continue }
        try { $dir = [IO.Path]::GetFullPath($place) } catch { continue }
        if ($dir.Length -gt 3) { $dir = $dir.TrimEnd('\') }
        while ($dir) {
            if (-not $seen.ContainsKey($dir.ToLowerInvariant())) {
                $seen[$dir.ToLowerInvariant()] = $true
                $isRepo = (Test-Path -LiteralPath (Join-Path $dir '.git')) -or (Test-Path -LiteralPath (Join-Path $dir 'status.yaml'))
                if ($isRepo -and -not $dir.Equals($homeDir, [StringComparison]::OrdinalIgnoreCase)) {
                    foreach ($leaf in 'settings.json', 'settings.local.json') {
                        $f = Join-Path $dir ('.claude\' + $leaf)
                        if (-not (Test-Path -LiteralPath $f)) { continue }
                        $rw = if (Test-Path -LiteralPath $f -PathType Leaf) { Get-RuleWords $f } else { $null }
                        if ($null -eq $rw) { $listed.ok = $false; continue }
                        foreach ($w in $rw) { & $add $w $dir }
                    }
                }
            }
            $parent = Split-Path -Parent $dir
            if (-not $parent -or $parent -eq $dir -or $parent.Length -le 3) { break }
            $dir = $parent
        }
    }
    return $listed
}
function Test-ListedScript([string] $Full, $Listed) {
    if (-not $Full) { return $false }
    if (-not $Listed -or -not $Listed.ok) { if (Test-ScriptFile $Full) { return $true } }
    if (-not $Listed) { return $false }
    $f = $Full.TrimEnd('\')
    $leaf = Split-Path -Leaf $f
    $real = $null
    foreach ($p in @($Listed.exact)) {
        if ($f.Equals($p, [StringComparison]::OrdinalIgnoreCase)) { return $true }
        # A junction on either path (the user-level skills folder): compared by the real places, same leaf only.
        if ((Split-Path -Leaf $p).Equals($leaf, [StringComparison]::OrdinalIgnoreCase) -and (Get-Command Resolve-RealPath -ErrorAction SilentlyContinue)) {
            try {
                if ($null -eq $real) { $real = Resolve-RealPath $f }
                if ($real.Equals((Resolve-RealPath $p), [StringComparison]::OrdinalIgnoreCase)) { return $true }
            } catch { }
        }
    }
    foreach ($t in @($Listed.tails)) { if ($f.EndsWith($t, [StringComparison]::OrdinalIgnoreCase)) { return $true } }
    foreach ($g in @($Listed.globs)) {
        # A malformed pattern of a rule (a lone `[`) matches nothing, never a failure (C-6.8).
        $hit = $false
        try { $hit = ($f -like $g) } catch { $hit = $false }
        if ($hit) { return $true }
    }
    return $false
}

# -- Whose call it is (hooks CONTRACT C-5.11, C-4.10, C-6.19) ---------------------------------------
# Test-BuilderCall <call>: true when what Claude Code sends with the call (its JSON, read) names the agent
# that made it as `builder` (`agent_type`), or its permission mode as `dontAsk` (`permission_mode`),
# capitals ignored; a field absent or empty: false. The three hooks use this one function: where a prompt
# is about to happen for such a call, it is refused instead, with $BuilderSentence.
$BuilderSentence = 'This call is not part of your pass: do not try it again, and do not reach the same end by another command, tool or path; carry on with the rest of the pass, and give this call word for word in your report under "left for the agent".'
function Test-BuilderCall($Call) {
    if ($null -eq $Call) { return $false }
    $agent = ''
    $mode = ''
    try { if ($Call.PSObject.Properties.Name -contains 'agent_type') { $agent = ([string] $Call.agent_type).Trim() } } catch { $agent = '' }
    try { if ($Call.PSObject.Properties.Name -contains 'permission_mode') { $mode = ([string] $Call.permission_mode).Trim() } } catch { $mode = '' }
    if ($agent -and $agent.Equals('builder', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    if ($mode -and $mode.Equals('dontAsk', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    return $false
}
