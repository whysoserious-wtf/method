<#
.SYNOPSIS
    Makes target/install-walk/ under the repository it sits in: the user folder someone else would have, for the
    install's by-hand walk (sync-claude.ps1 -To <that folder>), the same at each run.

.DESCRIPTION
    What an earlier run left in target/install-walk/ is removed first, and nothing else, ever: the folder's real
    path must be that folder under the repository's target/ (no junction on the way leading elsewhere), and a
    junction inside it is removed as a link, never followed; the new project an earlier walk made there
    (new-project/, its git folder included) goes with the rest, so each walk starts without it. Then it
    writes, with made-up values only:
      settings.json        settings of someone's own: two allow rules, one deny rule, a hook of their own,
                           model, theme, an env with one name of theirs, disableAllHooks true, permissions.defaultMode
      commands/notes.md    a command of their own under a skill's name
      commands/disk.md     an old pointer command of ours, in the exact form an earlier install wrote
    and no settings.own.json: the step on rules of one's own (H-7) adopts the sample's rules into
    target/install-walk/settings.own.json (sync-claude.ps1 -Own), so the clone's own file is never written; an
    earlier walk's goes with the rest at each run.
    Its last line is the folder's path.

.NOTES
    Windows PowerShell 5.1. Writes under target/install-walk/ only. The source stays ASCII.
#>
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\hooks\repo_root.ps1')
# The script sits in claude-code/install/: the repository is two levels up.
$repo = Split-Path -Parent (Split-Path -Parent (Resolve-RealPath $PSScriptRoot))
$walk = Join-Path $repo 'target\install-walk'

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
[void] [IO.Directory]::CreateDirectory((Join-Path $walk 'commands'))

$utf8 = New-Object System.Text.UTF8Encoding $false
$settings = @(
    '{',
    '  "model": "sonnet",',
    '  "theme": "dark",',
    '  "disableAllHooks": true,',
    '  "env": { "SAMPLE_TOOL_HOME": "D:/sample-user/tools" },',
    '  "permissions": {',
    '    "defaultMode": "acceptEdits",',
    '    "allow": [ "Bash(npm test *)", "Bash(make *)" ],',
    '    "deny": [ "Read(./private/**)" ]',
    '  },',
    '  "hooks": {',
    '    "PostToolUse": [ { "matcher": "Edit", "hooks": [ { "type": "command", "command": "echo the sample user''s own hook" } ] } ]',
    '  }',
    '}',
    ''
) -join "`n"
[IO.File]::WriteAllText((Join-Path $walk 'settings.json'), $settings, $utf8)
$notes = @('---', 'description: The sample user''s own notes command', '---', 'List the notes of this folder.', '') -join "`n"
[IO.File]::WriteAllText((Join-Path $walk 'commands\notes.md'), $notes, $utf8)
# The pointer as an earlier install wrote it: Set-Content -Encoding UTF8, a byte order mark, CRLF line ends.
$pointer = @(
    '---',
    'description: The disk keeper: what the builds weigh, and prune what is safe',
    '---',
    'Read `C:\software\method\.claude\commands\disk.md` and follow it exactly.',
    ''
) -join "`r`n"
[IO.File]::WriteAllText((Join-Path $walk 'commands\disk.md'), $pointer, (New-Object System.Text.UTF8Encoding $true))
Write-Output $walk
exit 0
