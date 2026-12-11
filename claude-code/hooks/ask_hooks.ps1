<#
.SYNOPSIS
    Ask the hooks by hand what they would answer, with nothing run (hooks CONTRACT C-6.17).

.DESCRIPTION
    Makes, fresh at each start, a small made-up sample under this repository's target/ask-hooks/ (any
    other place refused): the repository `garden` (its status.yaml: row `done` locked, row `review` ask,
    row `draft` open; done/ holding a VALIDATION.md with a run log and a CONTRACT.md with "Wanted, not
    promised yet"; tools/tidy.ps1, a script the lists let run without asking; config/anthropic_key, an
    empty file named like a key; a .git folder), the repository `orchard` beside it (another
    repository's push), the data folder `diary`, and `hooks-home`, a copy of the hooks of this folder
    with the sample's lists (garden the agent's own repository, diary the data folder) and its own
    local/logs, so the hooks judge the sample by its lists and log there. The markers of a yes live in
    the sample's `grants` folder (LOCALAPPDATA of the hooks' processes), never in the user's.
    Then a prompt, `hooks> `. A line typed is judged and answered in one line: `let through`, `asks`
    or `refused`, the hook's own reason, and for a prompt the kind the asks hook logged it under and
    whether a yes is ever remembered for it. The line is handed to the hooks through their real entry
    (the script run as a process, the call as UTF-8 JSON on stdin), in the order Claude Code calls
    them: the shell hook, the edit guard or the read hook before the call, then, when a prompt is about to happen,
    the asks hook. Where no hook speaks, the sample's lists are read as the lint reads them (deny,
    then ask, then allow; a pipe's every segment for an allow, any for a deny or an ask): "left to
    the lists". The line is never run; an edit, a write, a log, a wish or a tick changes no file of
    the sample: the hooks judge the file as it would be.
    Forms: a plain line is a shell call (PowerShell at the start); `bash` or `powershell` alone
    switches the shell; `cd <folder>` the folder of the sample the next calls run from (garden at
    the start); `edit <path>` an Edit, `write <path>` a Write, `read <path>` a Read (handed to the read
    hook, then left to the lists: their Read rules, the bare `Read` covering every read), a path from
    garden's root; `log` a new
    run-log row and `wish` a new wish in done/ (the two additions a lock lets through), `tick` a
    step's box ticked there; `yes` the owner's yes to the last thing that asked; `?` the forms; an
    empty line ends.
    -Line "<text>" [-Shell bash|powershell] and -Edit <path> answer once and exit 0 whatever the
    verdict; further arguments after -Line are more lines, answered in order in the same start
    (so `yes` can follow what asked); -Edit's is answered last.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/hooks/ask_hooks.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/hooks/ask_hooks.ps1 -Line "git push --force origin main"
    powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/hooks/ask_hooks.ps1 -Line "edit review/notes.md" "yes" "edit review/notes.md"

.NOTES
    Windows PowerShell 5.1. Writes only under target/ask-hooks/. The source stays ASCII.
#>
[CmdletBinding(PositionalBinding = $false)]
param(
    [string]$Line,
    [ValidateSet('bash', 'powershell')][string]$Shell = 'powershell',
    [string]$Edit,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$More
)
$ErrorActionPreference = 'Stop'
# No argument given: $More is $null, and @($null) holds one item; count the lines given, not the array.
$AhOnce = $PSBoundParameters.ContainsKey('Line') -or $PSBoundParameters.ContainsKey('Edit') -or @($More | Where-Object { $null -ne $_ }).Count -gt 0
$AhStartShell = $Shell
$AhLines = @()
if ($PSBoundParameters.ContainsKey('Line')) { $AhLines += $Line }
foreach ($m in @($More)) { if ($null -ne $m) { $AhLines += [string]$m } }
if ($PSBoundParameters.ContainsKey('Edit')) { $AhLines += ('edit ' + $Edit) }

# -- Its own repository, and the sample's place under its target/ ---------------------------------
$AhHooks = $PSScriptRoot
try { . (Join-Path $AhHooks 'repo_root.ps1') } catch { Write-Output 'ask_hooks: repo_root.ps1 not found beside this script; nothing judged'; exit 1 }
$AhReal = Resolve-RealPath $AhHooks
$AhRepo = $null
if ((Split-Path -Leaf $AhReal) -eq 'hooks' -and (Split-Path -Leaf (Split-Path -Parent $AhReal)) -eq 'claude-code') {
    $up = Split-Path -Parent (Split-Path -Parent $AhReal)
    if (Test-MethodRepo $up) { $AhRepo = $up }
}
if (-not $AhRepo) { Write-Output 'ask_hooks: this script is not in claude-code/hooks of a repository (no method/ and local/ above it); nothing judged'; exit 1 }
$AhTarget = Join-Path $AhRepo 'target'
$AhBox = Join-Path $AhTarget 'ask-hooks'
function Test-AhLink([string]$p) {
    $i = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
    return [bool]($i -and ($i.Attributes -band [IO.FileAttributes]::ReparsePoint))
}
if (Test-Path -LiteralPath $AhTarget) {
    if (Test-AhLink $AhTarget) { Write-Output ('ask_hooks: {0} is a link: the sample is made only in this repository''s own target/; nothing judged' -f $AhTarget); exit 1 }
} else { New-Item -ItemType Directory -Path $AhTarget | Out-Null }
# The sample's place, resolved: under this repository's target/, else refused.
$AhBoxReal = [IO.Path]::GetFullPath($AhBox)
$AhTargetReal = (Resolve-RealPath $AhTarget).TrimEnd('\')
if (-not $AhBoxReal.StartsWith($AhTargetReal + '\', [StringComparison]::OrdinalIgnoreCase) -or -not $AhTargetReal.Equals((Join-Path $AhRepo 'target'), [StringComparison]::OrdinalIgnoreCase)) {
    Write-Output ('ask_hooks: {0} is not under {1}: the sample is made nowhere else; nothing judged' -f $AhBoxReal, (Join-Path $AhRepo 'target')); exit 1
}

# A folder emptied without following a link: a link is removed as a link, its target never touched.
function Remove-AhTree([string]$dir) {
    if (Test-AhLink $dir) { [IO.Directory]::Delete($dir, $false); return }
    foreach ($c in @(Get-ChildItem -LiteralPath $dir -Force)) {
        if ($c.PSIsContainer) { Remove-AhTree $c.FullName }
        else { $c.Attributes = 'Normal'; [IO.File]::Delete($c.FullName) }
    }
    [IO.Directory]::Delete($dir, $false)
}
if (Test-Path -LiteralPath $AhBox) { Remove-AhTree $AhBox }

# -- The sample --------------------------------------------------------------------------------
$AhGarden = Join-Path $AhBox 'garden'
$AhOrchard = Join-Path $AhBox 'orchard'
$AhDiary = Join-Path $AhBox 'diary'
$AhHome = Join-Path $AhBox 'hooks-home'
$AhGrants = Join-Path $AhBox 'grants'
$AhSession = 'ask-hooks'
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Write-AhFile([string]$rel, [string[]]$lines) {
    $p = Join-Path $AhBox $rel
    $d = Split-Path -Parent $p
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
    $text = if ($lines.Count) { ($lines -join "`n") + "`n" } else { '' }
    [IO.File]::WriteAllText($p, $text, $utf8)
}
foreach ($d in @('garden\.git', 'orchard\.git', 'diary', 'hooks-home\method', 'hooks-home\claude-code\hooks', 'hooks-home\claude-code\lists', 'hooks-home\local\logs', 'grants')) {
    New-Item -ItemType Directory -Force -Path (Join-Path $AhBox $d) | Out-Null
}
Write-AhFile 'garden\.git\config' @()
Write-AhFile 'garden\status.yaml' @(
    '# The table of the sample made by claude-code/hooks/ask_hooks.ps1, fresh at each start.',
    'parts:',
    '  done:   { stage: validated, edits: locked, path: done }',
    '  review: { stage: design,    edits: ask,    path: review }',
    '  draft:  { stage: design,    edits: open,   path: draft }')
Write-AhFile 'garden\README.md' @('# garden', '', 'The sample of claude-code/hooks/ask_hooks.ps1: nothing here is real.')
Write-AhFile 'garden\done\README.md' @('# done', '', 'A part the owner locked.')
Write-AhFile 'garden\done\VALIDATION.md' @('# done - validation', '', '## 1. By hand', '',
    '- [ ] **H-1** The part does what its contract says.', '  - Do: run it. See: it runs. Proves: C-1.1.', '',
    '## 2. Run log', '', '| Date | Who | Steps | Verdict | Notes |', '|---|---|---|---|---|',
    '| 2026-01-01 | the owner | H-1 | green | the first walk |')
Write-AhFile 'garden\done\CONTRACT.md' @('# done - contract', '', '## 1. Role', '', '- **C-1.1** It does one thing.', '',
    '## 8. Wanted, not promised yet', '', '- a wish already there', '', '## 9. Non-goals', '', 'none')
Write-AhFile 'garden\review\notes.md' @('# review', '', 'A part under ask: the first edit of a session prompts.')
Write-AhFile 'garden\draft\notes.md' @('# draft', '', 'A part left open.')
Write-AhFile 'garden\tools\tidy.ps1' @("Write-Output 'tidy'")
Write-AhFile 'garden\config\anthropic_key' @()
Write-AhFile 'orchard\.git\config' @()
Write-AhFile 'orchard\status.yaml' @('parts:')
Write-AhFile 'orchard\README.md' @('# orchard', '', 'Another repository of the sample.')
Write-AhFile 'diary\notes.md' @('# diary', '', 'A data folder of the sample: the owner''s own data, never code.')
Write-AhFile 'hooks-home\local\README.md' @('The hooks'' copies of the sample log here.')
foreach ($f in 'one_command.ps1', 'guard_edits.ps1', 'guard_reads.ps1', 'asks.ps1', 'grant.ps1', 'repo_root.ps1', 'data_folders.ps1') {
    Copy-Item -LiteralPath (Join-Path $AhHooks $f) -Destination (Join-Path $AhHome 'claude-code\hooks')
}
$g = $AhGarden.Replace('\', '/')
$AhListsObj = [ordered]@{
    env         = [ordered]@{ METHOD_PUSH_REPOS = $g; METHOD_DATA_FOLDERS = $AhDiary.Replace('\', '/') }
    permissions = [ordered]@{
        allow = @('PowerShell(Get-Content *)', 'PowerShell(Get-ChildItem *)', 'PowerShell(Copy-Item *)',
            'Bash(cat *)', 'Bash(head *)', 'Bash(ls *)', 'Bash(sort *)', 'Bash(uniq *)',
            ('PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File ' + $g + '/tools/tidy.ps1 *)'),
            ('Edit(' + $g + '/**)'), ('Write(' + $g + '/**)'), 'Read', 'Grep', 'Glob')
        ask   = @('PowerShell(Get-Content *diary*)', 'Bash(cat *diary*)')
        deny  = @('PowerShell(Stop-Computer *)', 'Bash(shutdown *)')
    }
}
[IO.File]::WriteAllText((Join-Path $AhHome 'claude-code\lists\settings.user.json'), ($AhListsObj | ConvertTo-Json -Depth 5), $utf8)
$AhLog = Join-Path $AhHome ('local\logs\asks-{0}.log' -f $env:COMPUTERNAME)

# The shell hook's reading of a line (its pipe segments), for the lists, as the lint loads it.
. (Join-Path $AhHome 'claude-code\hooks\one_command.ps1') -Lib
$ErrorActionPreference = 'Stop'

# -- The hooks, through their real entry ----------------------------------------------------------
function ConvertTo-AhJson([string]$s) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"')
    foreach ($ch in $s.ToCharArray()) {
        $c = [int]$ch
        if ($ch -eq '"') { [void]$sb.Append('\"') }
        elseif ($ch -eq '\') { [void]$sb.Append('\\') }
        elseif ($c -eq 10) { [void]$sb.Append('\n') }
        elseif ($c -eq 13) { [void]$sb.Append('\r') }
        elseif ($c -eq 9) { [void]$sb.Append('\t') }
        elseif ($c -lt 32) { [void]$sb.Append(('\u{0:x4}' -f $c)) }
        else { [void]$sb.Append($ch) }
    }
    [void]$sb.Append('"')
    return $sb.ToString()
}
# The call as Claude Code writes it to a hook's stdin.
function Get-AhCall([string]$hookEvent, [string]$tool, [string]$inJson) {
    $j = '{"session_id":"' + $AhSession + '","transcript_path":"","cwd":' + (ConvertTo-AhJson $script:AhCwd) +
        ',"permission_mode":"default","hook_event_name":"' + $hookEvent + '","tool_name":"' + $tool + '","tool_input":' + $inJson
    if ($hookEvent -eq 'PostToolUse') { $j += ',"tool_response":{}' }
    return $j + '}'
}
# One hook run as Claude Code starts it: a process, the JSON as UTF-8 bytes on stdin, no byte-order mark;
# its markers in the sample's grants folder, no METHOD_REPO.
function Invoke-AhHook([string]$name, [string]$json, [switch]$Grant) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'powershell.exe'
    $psi.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $AhHome ('claude-code\hooks\' + $name)) + '"' + $(if ($Grant) { ' -Grant' } else { '' })
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $psi.EnvironmentVariables['LOCALAPPDATA'] = $AhGrants
    foreach ($v in @('METHOD_REPO')) { if ($psi.EnvironmentVariables.ContainsKey($v)) { $psi.EnvironmentVariables.Remove($v) } }
    $inWas = [Console]::InputEncoding
    try { [Console]::InputEncoding = $utf8 } catch { }
    try { $proc = [System.Diagnostics.Process]::Start($psi) } finally { try { [Console]::InputEncoding = $inWas } catch { } }
    $bytes = $utf8.GetBytes($json)
    $proc.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
    $proc.StandardInput.Close()
    $errTask = $proc.StandardError.ReadToEndAsync()
    $out = $proc.StandardOutput.ReadToEnd()
    $err = $errTask.Result
    $proc.WaitForExit()
    return [pscustomobject]@{ code = $proc.ExitCode; out = $out.Trim(); err = (($err -split "`r?`n" | Where-Object { $_.Trim() }) -join ' ') }
}
function Get-AhDecision($r) {
    $d = [pscustomobject]@{ decision = ''; reason = '' }
    foreach ($l in ($r.out -split "`r?`n")) {
        if (-not $l.Trim().StartsWith('{')) { continue }
        try { $o = $l | ConvertFrom-Json } catch { continue }
        $h = $o.hookSpecificOutput
        if (-not $h) { continue }
        if ($h.permissionDecision) { $d.decision = [string]$h.permissionDecision; $d.reason = [string]$h.permissionDecisionReason }
        elseif ($h.decision -and $h.decision.behavior) { $d.decision = [string]$h.decision.behavior }
    }
    return $d
}
function Get-AhOneLine([string]$s) { return ($s -replace '\s+', ' ').Trim() }

# -- The sample's lists, read as the lint reads them ------------------------------------------------
$AhLists = Get-Content -LiteralPath (Join-Path $AhHome 'claude-code\lists\settings.user.json') -Raw -Encoding UTF8 | ConvertFrom-Json
function ConvertTo-AhRuleRegex([string]$inner) {
    if ($inner.EndsWith(' *')) { return '^' + [regex]::Escape($inner.Substring(0, $inner.Length - 2)).Replace('\*', '.*') + '( .*)?$' }
    return '^' + [regex]::Escape($inner).Replace('\*', '.*') + '$'
}
function Get-AhRules([string]$which, [string]$tool) {
    $out = @()
    foreach ($r in @($AhLists.permissions.$which)) {
        if ([string]$r -match ('^{0}\((.*)\)$' -f $tool)) { $out += [pscustomobject]@{ rule = [string]$r; inner = $Matches[1] } }
    }
    return $out
}
function Find-AhShellRule($rules, [string]$seg, [string]$tool) {
    $opt = if ($tool -eq 'PowerShell') { 'IgnoreCase' } else { 'None' }
    foreach ($r in @($rules)) { if ([regex]::IsMatch($seg, (ConvertTo-AhRuleRegex $r.inner), $opt)) { return $r.rule } }
    return ''
}
# deny, then ask (any segment), then allow (every segment); nothing: no rule decides.
function Get-AhListsShell([string]$tool, [string]$cmd) {
    $segs = @()
    try { $segs = @(Split-Pipeline $cmd $tool | ForEach-Object { [string]$_.line }) } catch { $segs = @($cmd) }
    if (-not $segs.Count) { $segs = @($cmd) }
    foreach ($which in 'deny', 'ask') {
        $rules = Get-AhRules $which $tool
        foreach ($s in $segs) { $hit = Find-AhShellRule $rules $s.Trim() $tool; if ($hit) { return [pscustomobject]@{ v = $which; rule = $hit } } }
    }
    $rules = Get-AhRules 'allow' $tool
    $first = ''
    foreach ($s in $segs) {
        $hit = Find-AhShellRule $rules $s.Trim() $tool
        if (-not $hit) { return [pscustomobject]@{ v = ''; rule = '' } }
        if (-not $first) { $first = $hit }
    }
    return [pscustomobject]@{ v = 'allow'; rule = $first }
}
# An Edit or Write rule: its path read as a plain glob on the file's full path (`**` any folders, `*`
# within one), forward slashes, capitals ignored; not Claude Code's whole matching.
function Get-AhListsEdit([string]$tool, [string]$full) {
    $f = $full.Replace('\', '/')
    foreach ($which in 'deny', 'ask', 'allow') {
        foreach ($r in @(Get-AhRules $which $tool)) {
            $p = $r.inner.Replace('\', '/')
            $rx = '^' + [regex]::Escape($p).Replace('\*\*', '.*').Replace('\*', '[^/]*') + '$'
            if ([regex]::IsMatch($f, $rx, 'IgnoreCase')) { return [pscustomobject]@{ v = $which; rule = $r.rule } }
        }
    }
    return [pscustomobject]@{ v = ''; rule = '' }
}
# A Read rule: `Read(<glob>)` read as an Edit rule is; the bare name `Read` in a list covers every read.
function Get-AhListsRead([string]$full) {
    $r = Get-AhListsEdit 'Read' $full
    if ($r.v) { return $r }
    foreach ($which in 'deny', 'ask', 'allow') {
        if (@($AhLists.permissions.$which) -contains 'Read') { return [pscustomobject]@{ v = $which; rule = 'Read' } }
    }
    return [pscustomobject]@{ v = ''; rule = '' }
}

# -- The judgment of one call ---------------------------------------------------------------------
$script:AhCwd = $AhGarden
$script:AhTool = if ($AhStartShell -eq 'bash') { 'Bash' } else { 'PowerShell' }
$script:AhLast = $null
function Get-AhLogCount { if (Test-Path -LiteralPath $AhLog) { return @(Get-Content -LiteralPath $AhLog -Encoding UTF8).Count }; return 0 }
function Get-AhLogNew([int]$before) {
    if (-not (Test-Path -LiteralPath $AhLog)) { return $null }
    $all = @(Get-Content -LiteralPath $AhLog -Encoding UTF8)
    if ($all.Count -le $before) { return $null }
    $f = ([string]$all[$all.Count - 1]) -split ' \| ', 5
    if ($f.Count -lt 4) { return $null }
    return [pscustomobject]@{ verdict = $f[1].Trim(); what = $f[3].Trim() }
}
# A prompt is about to happen: the asks hook speaks, as Claude Code calls it (PermissionRequest).
function Invoke-AhAsk([string]$tool, [string]$inJson, [string]$why, [string]$typed) {
    $n = Get-AhLogCount
    $r = Invoke-AhHook 'asks.ps1' (Get-AhCall 'PermissionRequest' $tool $inJson)
    $d = Get-AhDecision $r
    $e = Get-AhLogNew $n
    if ($d.decision -eq 'allow') {
        $how = if ($e -and $e.what.EndsWith(' granted')) { 'granted up front' } else { 'a yes earlier in this session' }
        $what = if ($e) { $e.what } else { '' }
        return ('let through | {0}; the asks hook: "{1}", {2}, no prompt (logged auto)' -f $why, $what, $how)
    }
    $script:AhLast = [pscustomobject]@{ tool = $tool; inJson = $inJson; typed = $typed; cwd = $script:AhCwd }
    if (-not $e) { return ('asks | {0} | the asks hook logged nothing' -f $why) }
    if ($e.verdict -eq 'never') { return ('asks | {0} | logged as "{1}", never remembered: asked every time' -f $why, $e.what) }
    if ($e.what.EndsWith(' once')) { return ('asks | {0} | logged as "{1}", never remembered: a yes covers that call only, asked every time' -f $why, $e.what.Substring(0, $e.what.Length - 5)) }
    return ('asks | {0} | logged as "{1}", a yes is remembered for the rest of the session' -f $why, $e.what)
}
# Before the call: the hook's decision; the lists where it is silent; then the prompt, if one.
function Get-AhVerdict([string]$who, $r, $lists, [string]$tool, [string]$inJson, [string]$typed) {
    if ($r.code -ne 0) { return ('refused | {0}: {1}' -f $who, (Get-AhOneLine $r.err)) }
    $d = Get-AhDecision $r
    if ($d.decision -eq 'deny') { return ('refused | {0}: {1}' -f $who, (Get-AhOneLine $d.reason)) }
    $why = if ($d.decision) { '{0}: {1}' -f $who, (Get-AhOneLine $d.reason) } else { '{0} is silent' -f $who }
    if ($lists.v -eq 'deny') { return ('refused | {0}; left to the lists: denied by {1}' -f $why, $lists.rule) }
    if ($lists.v -eq 'ask') { return (Invoke-AhAsk $tool $inJson ('{0}; the lists ask: {1}' -f $why, $lists.rule) $typed) }
    if ($d.decision -eq 'ask') { return (Invoke-AhAsk $tool $inJson $why $typed) }
    if ($d.decision -eq 'allow') { return ('let through | {0}' -f $why) }
    if ($lists.v -eq 'allow') { return ('let through | {0}; left to the lists: allowed by {1}' -f $why, $lists.rule) }
    return (Invoke-AhAsk $tool $inJson ('{0}; left to the lists: no rule allows it, a prompt' -f $why) $typed)
}
function Get-AhShellAnswer([string]$cmd) {
    $tool = $script:AhTool
    $inJson = '{"command":' + (ConvertTo-AhJson $cmd) + '}'
    $r = Invoke-AhHook 'one_command.ps1' (Get-AhCall 'PreToolUse' $tool $inJson)
    return (Get-AhVerdict 'the shell hook' $r (Get-AhListsShell $tool $cmd) $tool $inJson $cmd)
}
# A path from garden's root (or absolute), inside the sample; else nothing.
function Resolve-AhPath([string]$p) {
    $p = $p.Trim().Trim('"', "'")
    if (-not $p) { return $null }
    try {
        $full = if ([IO.Path]::IsPathRooted($p)) { $p } else { Join-Path $AhGarden $p }
        $full = [IO.Path]::GetFullPath($full)
    } catch { return $null }
    if (-not $full.StartsWith($AhBoxReal.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { return $null }
    return $full.TrimEnd('\')
}
function Read-AhText([string]$full) {
    if (Test-Path -LiteralPath $full -PathType Leaf) { return [IO.File]::ReadAllText($full, $utf8) }
    return $null
}
$AhTyped = 'a line typed at the hooks> prompt'
function Get-AhEditAnswer([string]$tool, [string]$full, [string]$old, [string]$new, [string]$typed) {
    if ($tool -eq 'Write') { $inJson = '{"file_path":' + (ConvertTo-AhJson $full) + ',"content":' + (ConvertTo-AhJson $new) + '}' }
    else { $inJson = '{"file_path":' + (ConvertTo-AhJson $full) + ',"old_string":' + (ConvertTo-AhJson $old) + ',"new_string":' + (ConvertTo-AhJson $new) + ',"replace_all":false}' }
    $r = Invoke-AhHook 'guard_edits.ps1' (Get-AhCall 'PreToolUse' $tool $inJson)
    return (Get-AhVerdict 'the edit guard' $r (Get-AhListsEdit $tool $full) $tool $inJson $typed)
}
# An Edit appends a line after the file's last one; a Write is the file with that line added.
function Get-AhFileAnswer([string]$tool, [string]$path, [string]$typed) {
    $full = Resolve-AhPath $path
    if (-not $full) { return ('not judged | {0} is not a file of the sample: give a path from garden''s root' -f $path.Trim()) }
    $text = Read-AhText $full
    if ($tool -eq 'Write') {
        $content = if ($text) { $text.TrimEnd("`r", "`n") + "`n" + $AhTyped + "`n" } else { $AhTyped + "`n" }
        return (Get-AhEditAnswer 'Write' $full '' $content $typed)
    }
    $last = ''
    if ($text) { $last = @($text.Replace("`r`n", "`n").Split("`n") | Where-Object { $_.Trim() } | Select-Object -Last 1) -join '' }
    if (-not $last) { return (Get-AhEditAnswer 'Edit' $full '(the file is empty or not there)' $AhTyped $typed) }
    return (Get-AhEditAnswer 'Edit' $full $last ($last + "`n" + $AhTyped) $typed)
}
# A Read of a file or a folder of the sample, a path from garden's root: the read hook, then the lists.
function Get-AhReadAnswer([string]$path) {
    $full = Resolve-AhPath $path
    if (-not $full) { return ('not judged | {0} is not a file or a folder of the sample: give a path from garden''s root' -f $path.Trim()) }
    $inJson = '{"file_path":' + (ConvertTo-AhJson $full) + '}'
    $r = Invoke-AhHook 'guard_reads.ps1' (Get-AhCall 'PreToolUse' 'Read' $inJson)
    return (Get-AhVerdict 'the read hook' $r (Get-AhListsRead $full) 'Read' $inJson ('read ' + $path.Trim()))
}
function Get-AhDoneAnswer([string]$what) {
    $val = Join-Path $AhGarden 'done\VALIDATION.md'
    $con = Join-Path $AhGarden 'done\CONTRACT.md'
    switch ($what) {
        'log'  { $row = '| 2026-01-01 | the owner | H-1 | green | the first walk |'; return (Get-AhEditAnswer 'Edit' $val $row ($row + "`n| 2026-01-02 | the owner | H-1 | green | a row typed at the prompt |") 'log') }
        'wish' { $w = '- a wish already there'; return (Get-AhEditAnswer 'Edit' $con $w ($w + "`n- a wish typed at the prompt") 'wish') }
        'tick' { return (Get-AhEditAnswer 'Edit' $val '- [ ] **H-1**' '- [x] **H-1**' 'tick') }
    }
}
# The owner's yes to the last call that asked: the hooks that run after a call are told it ran.
function Get-AhYesAnswer {
    $l = $script:AhLast
    if (-not $l) { return 'yes | nothing has asked yet: a yes goes to the last line that asked' }
    $was = $script:AhCwd
    $script:AhCwd = $l.cwd
    $n = Get-AhLogCount
    $post = Get-AhCall 'PostToolUse' $l.tool $l.inJson
    $null = Invoke-AhHook 'asks.ps1' $post -Grant
    if ($l.tool -in @('Edit', 'Write')) { $null = Invoke-AhHook 'guard_edits.ps1' $post -Grant }
    $script:AhCwd = $was
    $e = Get-AhLogNew $n
    $script:AhLast = $null
    if ($e -and $e.verdict -eq 'yes') { return ('yes | your yes to "{0}": the asks hook remembers "{1}" for the session; type the line again' -f $l.typed, $e.what) }
    $guard = if ($l.tool -in @('Edit', 'Write')) { '; the edit guard was told the edit went through' } else { '' }
    return ('yes | your yes to "{0}": the asks hook keeps no yes for it{1}; type the line again' -f $l.typed, $guard)
}
function Get-AhCdAnswer([string]$p) {
    $p = $p.Trim().Trim('"', "'")
    try {
        $full = if ([IO.Path]::IsPathRooted($p)) { $p } else { Join-Path $script:AhCwd $p }
        $full = [IO.Path]::GetFullPath($full).TrimEnd('\')
    } catch { $full = '' }
    $inside = $full -and ($full.Equals($AhBoxReal.TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase) -or $full.StartsWith($AhBoxReal.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase))
    if (-not $inside -or -not (Test-Path -LiteralPath $full -PathType Container)) { return ('cd | {0} is not a folder of the sample; the calls still run from {1}' -f $p, (Get-AhHere)) }
    $script:AhCwd = $full
    return ('cd | the next calls run from {0}' -f (Get-AhHere))
}
function Get-AhHere {
    $b = $AhBoxReal.TrimEnd('\')
    if ($script:AhCwd.Length -le $b.Length) { return 'the sample''s folder' }
    return $script:AhCwd.Substring($b.Length + 1).Replace('\', '/')
}
$AhHelp = @(
    'a line          a shell call, read in the shell that is on (PowerShell at the start)',
    'bash, powershell  the shell the next lines are read as',
    'cd <folder>     the folder of the sample the next calls run from (garden at the start)',
    'edit <path>     an Edit of a file of the sample, a path from garden''s root; write <path> a Write',
    'read <path>     a Read of a file or a folder of the sample, a path from garden''s root',
    'log, wish       a run-log row, a wish: the two additions the locked row done lets through; tick a step''s box',
    'yes             your yes to the last thing that asked; type that line again to see what a session does next',
    'an empty line   ends; nothing typed is ever run, no file of the sample changes')
function Get-AhAnswer([string]$typed) {
    $t = $typed.Trim()
    try {
        if ($t -eq '?') { return $AhHelp }
        if ($t -ieq 'bash') { $script:AhTool = 'Bash'; return 'bash | Bash on: the next lines are Bash calls' }
        if ($t -ieq 'powershell') { $script:AhTool = 'PowerShell'; return 'powershell | PowerShell on: the next lines are PowerShell calls' }
        if ($t -ieq 'yes') { return (Get-AhYesAnswer) }
        if ($t -in @('log', 'wish', 'tick')) { return (Get-AhDoneAnswer $t.ToLowerInvariant()) }
        if ($t -match '^(?i:edit)\s+(.+)$') { return (Get-AhFileAnswer 'Edit' $Matches[1] $t) }
        if ($t -match '^(?i:write)\s+(.+)$') { return (Get-AhFileAnswer 'Write' $Matches[1] $t) }
        if ($t -match '^(?i:read)\s+(.+)$') { return (Get-AhReadAnswer $Matches[1]) }
        if ($t -match '^(?i:cd)\s+(.+)$') { return (Get-AhCdAnswer $Matches[1]) }
        return (Get-AhShellAnswer $typed.TrimEnd())
    } catch {
        return ('not judged | the tool failed: {0}' -f (($_.Exception.Message -split "`r?`n")[0]))
    }
}

# -- Once, or the prompt ------------------------------------------------------------------------
if ($AhOnce) {
    foreach ($l in $AhLines) {
        if (-not $l.Trim()) { continue }
        foreach ($a in @(Get-AhAnswer $l)) { Write-Output $a }
    }
    exit 0
}
Write-Output ('The hooks of this folder, asked what they would answer; nothing typed is run. The sample: {0} (garden, orchard, diary).' -f $AhBoxReal)
Write-Output '? lists the forms; an empty line ends.'
# Lines piped in are read by a reader of the tool's own, made once, as UTF-8: [Console]::In is rebuilt each
# time a hook is started (the input encoding set for its stdin), and what it had read ahead would be lost.
$AhStdin = $null
if ([Console]::IsInputRedirected) { $AhStdin = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), $utf8) }
while ($true) {
    [Console]::Out.Write('hooks> ')
    [Console]::Out.Flush()
    $in = if ($AhStdin) { $AhStdin.ReadLine() } else { [Console]::In.ReadLine() }
    if ($null -eq $in -or -not $in.Trim()) { break }
    foreach ($a in @(Get-AhAnswer $in)) { Write-Output $a }
}
exit 0
