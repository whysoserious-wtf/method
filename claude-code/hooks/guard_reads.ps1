<#
.SYNOPSIS
    Hook on reads: a read by Read, Grep or Glob of the owner's data folders asks every time (hooks CONTRACT
    C-7.1 to C-7.6).

.DESCRIPTION
    PreToolUse on Read, Grep and Glob: reads the call as JSON on stdin (the UTF-8 bytes Claude Code sends) and
    judges the paths it reads (data_folders.ps1's Get-DataReadReach): Read's file_path; Grep's path, else the
    call's folder (cwd), and its glob when it holds an absolute path; Glob's path, else the call's folder, and
    its pattern from there (an absolute pattern as it is). Each is compared as text with the data folders of
    the lists (`env.METHOD_DATA_FOLDERS`, the owner's own file's value first: Get-DataFolders), never asked of
    the disk under a data folder:
      - a data folder, a file or a folder under one, a folder that holds one, a pattern that can reach one, a
        path written elsewhere whose real place (junctions and links followed) is one of those, or a path in
        a form no folder can be compared with (a network path): ask, the reason naming the data folder; no
        yes is ever remembered (the asks hook logs it `never`, its kind the tool and the folder's name);
      - a path under an open folder of a data folder (`env.METHOD_DATA_OPEN`), or written elsewhere with its
        real place there: silent, as any other read;
      - anything else: silent.
    A builder's call (Test-BuilderCall: its agent `builder`, or the permission mode `dontAsk`): where it would
    ask, refused, the reason followed by the builder's sentence; a read under an open folder, as written or by
    its real place, refused too.
    The data folders' value absent, or the lists unreadable or not found: every read asked, one line on the
    error stream saying why. The value empty: every read silent. Another tool: silent. Input that is not JSON,
    empty input, a Read with no file_path, a Glob with no pattern, or any failure of the hook: refused with
    one line on the error stream and exit 2 (a block, the hook wired with "onFailure": "block").
    It reads its input and the data folders' values, nothing else: no table, no rule list.

.EXAMPLE
    echo '{"session_id":"s1","cwd":"C:\\software\\app","tool_name":"Read","tool_input":{"file_path":"C:\\software\\app\\README.md"}}' |
        powershell -NoProfile -ExecutionPolicy Bypass -File <the repository>/claude-code/hooks/guard_reads.ps1

.NOTES
    Windows PowerShell 5.1. Reads only. The source stays ASCII.
#>
$ErrorActionPreference = 'Stop'

# A refusal when the hook cannot judge: one line on the error stream, exit 2.
function Stop-Refused([string]$why) {
    [Console]::Error.WriteLine(('guard_reads: refused, {0}' -f $why))
    exit 2
}
function Write-Decision([string]$decision, [string]$reason) {
    $answer = @{ hookSpecificOutput = @{ hookEventName = 'PreToolUse'; permissionDecision = $decision; permissionDecisionReason = $reason } }
    Write-Output ($answer | ConvertTo-Json -Compress -Depth 4)
}

try {
    # The repository of this hook, and the reader of the data folders beside it.
    $repo = $null
    try { . (Join-Path $PSScriptRoot 'repo_root.ps1'); $repo = Get-HookRepo $PSScriptRoot } catch { $repo = $null }
    try { . (Join-Path $PSScriptRoot 'data_folders.ps1') } catch { Stop-Refused 'data_folders.ps1 not found beside the hook: no read can be judged' }
    $ErrorActionPreference = 'Stop'

    # The UTF-8 bytes Claude Code sends, never the console's code page.
    $reader = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), (New-Object System.Text.UTF8Encoding($false)))
    $raw = $reader.ReadToEnd()
    if (-not $raw -or -not $raw.Trim()) { Stop-Refused 'the hook got no input' }
    $call = $null
    try { $call = $raw | ConvertFrom-Json } catch { Stop-Refused 'the hook input is not JSON' }
    if ($call -isnot [System.Management.Automation.PSCustomObject]) { Stop-Refused 'the hook input is not a JSON object' }
    $tool = [string] $call.tool_name
    if ($tool -notin @('Read', 'Grep', 'Glob')) { exit 0 }
    $in = $call.tool_input
    if ($in -isnot [System.Management.Automation.PSCustomObject]) { Stop-Refused ('a {0} call with no input' -f $tool) }
    $builder = [bool] (Test-BuilderCall $call)
    $sentence = $BuilderSentence
    $cwd = [string] $call.cwd

    function Write-Ask([string]$reason) {
        if ($builder) { Write-Decision 'deny' ('{0}. {1}' -f $reason.TrimEnd('.'), $sentence); return }
        Write-Decision 'ask' $reason
    }

    $folders = if ($repo) { Get-DataFolders $repo } else { $null }
    if ($null -eq $folders) {
        # The safe side: a path the tool needs is still required; then every read asked.
        if ($null -eq (Get-DataReadTargets $tool $in $(if ($cwd) { $cwd } else { [Environment]::CurrentDirectory }))) { Stop-Refused ('a {0} call with no path, where the tool needs one' -f $tool) }
        $why = if ($repo) { 'no METHOD_DATA_FOLDERS in the lists (absent, or the lists unreadable)' } else { 'the repository of this hook not found (no method/ and local/ above its folder, none named by METHOD_REPO)' }
        [Console]::Error.WriteLine(('guard_reads: {0}: every read asked until the value is there (an empty value names no data folder)' -f $why))
        Write-Ask ('{0}: the data folders cannot be compared with this read, asked every time (hooks C-7.6)' -f $why)
        exit 0
    }
    if (-not @($folders).Count) {
        if ($null -eq (Get-DataReadTargets $tool $in $(if ($cwd) { $cwd } else { [Environment]::CurrentDirectory }))) { Stop-Refused ('a {0} call with no path, where the tool needs one' -f $tool) }
        exit 0
    }
    # The open folders are read only when a path reaches a data folder: an ordinary read reads the lists once.
    $r = Get-DataReadReach $tool $in $cwd $folders @()
    if ($r.none) { Stop-Refused ('a {0} call with no path, where the tool needs one' -f $tool) }
    if ($r.data) {
        $open = @()
        try { $open = @(Get-DataOpen $repo $folders) } catch { $open = @() }
        if ($open.Count) { $r = Get-DataReadReach $tool $in $cwd $folders $open }
    }
    if ($r.data) {
        $name = Split-Path -Leaf $r.data
        $how = switch ($r.how) { 'holds' { 'a folder that holds the data folder' } 'pattern' { 'a pattern that can reach the data folder' } default { 'under the data folder' } }
        if ($r.through) { $how += ', its real place reached through a junction or a link' }
        Write-Ask ('{0} reads {1}: {2} {3}, the owner''s own; asked every time, never remembered (hooks C-7.1)' -f $tool, $r.path, $how, $name)
        exit 0
    }
    if ($r.odd) {
        Write-Ask ('{0} reads {1}: {2}, which no data folder can be compared with; asked every time, never remembered (hooks C-7.1)' -f $tool, $r.path, $r.odd)
        exit 0
    }
    if ($r.open -and $builder) {
        Write-Decision 'deny' ('{0} reads {1}: under the open folder {2} of a data folder, the owner''s own; a builder never reads there (hooks C-7.5). {3}' -f $tool, $r.path, $r.open.label, $sentence)
        exit 0
    }
    exit 0
} catch {
    Stop-Refused ('the hook failed: ' + (($_.Exception.Message -split "`r?`n")[0]))
}
