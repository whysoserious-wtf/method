<#
.SYNOPSIS
    Adds Claude Code to a project of the method: CLAUDE.md pointing at AGENTS.md, the two hooks of the edit guard
    wired in .claude/settings.json, the edit guard and the feedback reader under scripts/, the worktrees' folder
    ignored by git. A file already there is kept and named.

.DESCRIPTION
    Every piece is taken from the repository this script sits in, found from the script's own folder (every
    junction on the way followed), at the moment it runs:
      CLAUDE.md                       two lines pointing at AGENTS.md, the project's reading order for every agent
      .claude/settings.json           the edit guard wired before an edit and after it (PreToolUse, PostToolUse)
      scripts/hooks/guard_edits.ps1   a copy of claude-code/hooks/guard_edits.ps1
      scripts/read_feedback.ps1       a copy of claude-code/skills/feedback/scripts/read_feedback.ps1
      .gitignore                      the line .claude/worktrees/ added when it is not there (the file made when
                                      there is none)
    A file that is already there is never replaced: one line `kept -> <file>`. Each file written: one line
    `wrote -> <file>`; the line added to .gitignore: `added -> .gitignore (.claude/worktrees/)`. No commit, nothing
    written outside the folder. The last line is `Claude Code added -> <folder>`.
    Refused, nothing written, one sentence saying what is expected: no folder, a folder that is not there, a
    folder that is no project of the method (no status.yaml), a piece of this repository missing.

.PARAMETER Path
    The project's folder, a project of the method (start/new-project.ps1 makes one). Relative to the current folder.

.PARAMETER Preview
    Prints `would write -> <file>` for each file it would write, `kept -> <file>` for each one there and
    `would add -> .gitignore (.claude/worktrees/)`, writes nothing, and ends on `nothing written`.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/install/add-to-project.ps1 -Path ../my-project

.NOTES
    Windows PowerShell 5.1. No download. The source stays ASCII. Exit 0 when added (or the preview printed), 1
    when refused.
#>
[CmdletBinding()]
param(
    [string] $Path,
    [switch] $Preview
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\hooks\repo_root.ps1')
# The script sits in claude-code/install/: the repository is two levels up.
$repo = Split-Path -Parent (Split-Path -Parent (Resolve-RealPath $PSScriptRoot))
$utf8 = New-Object System.Text.UTF8Encoding $false

function Stop-Refused([string] $why) {
    Write-Output ('refused: {0}; nothing written' -f $why)
    exit 1
}

if (-not $Path -or -not $Path.Trim()) { Stop-Refused 'a folder is expected, -Path <the project''s folder>' }
$full = $Path
if (-not [IO.Path]::IsPathRooted($full)) { $full = Join-Path (Get-Location).ProviderPath $full }
$folder = [IO.Path]::GetFullPath($full)
if ($folder.Length -gt 3) { $folder = $folder.TrimEnd('\', '/') }
if (-not (Test-Path -LiteralPath $folder -PathType Container)) { Stop-Refused ('{0} is not a folder: the folder of a project of the method is expected' -f $folder) }
if (-not (Test-Path -LiteralPath (Join-Path $folder 'status.yaml') -PathType Leaf)) {
    Stop-Refused ('{0} holds no status.yaml: a project of the method is expected (start/new-project.ps1 makes one)' -f $folder)
}

# The pieces, read here and now.
$guard = Join-Path $repo 'claude-code\hooks\guard_edits.ps1'
$reader = Join-Path $repo 'claude-code\skills\feedback\scripts\read_feedback.ps1'
foreach ($piece in @($guard, $reader)) {
    if (-not (Test-Path -LiteralPath $piece -PathType Leaf)) { Stop-Refused ('the piece {0} is not here' -f $piece) }
}

$pointer = "Read AGENTS.md first: it is this project's reading order, the same for every agent.`n@AGENTS.md`n"
$settingsText = (@(
    '{',
    '  "hooks": {',
    '    "PreToolUse": [',
    '      {',
    '        "matcher": "Edit|Write|MultiEdit|NotebookEdit",',
    '        "hooks": [',
    '          {',
    '            "type": "command",',
    '            "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"$CLAUDE_PROJECT_DIR/scripts/hooks/guard_edits.ps1\"",',
    '            "timeout": 15',
    '          }',
    '        ]',
    '      }',
    '    ],',
    '    "PostToolUse": [',
    '      {',
    '        "matcher": "Edit|Write|MultiEdit|NotebookEdit",',
    '        "hooks": [',
    '          {',
    '            "type": "command",',
    '            "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"$CLAUDE_PROJECT_DIR/scripts/hooks/guard_edits.ps1\" -Grant",',
    '            "timeout": 15',
    '          }',
    '        ]',
    '      }',
    '    ]',
    '  }',
    '}'
) -join "`n") + "`n"

# What the step writes, in order: a text written, or a file copied whole.
$plan = New-Object System.Collections.ArrayList
function Add-Text([string] $rel, [string] $text) { [void] $plan.Add([pscustomobject]@{ rel = $rel; text = $text; from = $null }) }
function Add-Copy([string] $rel, [string] $from) { [void] $plan.Add([pscustomobject]@{ rel = $rel; text = $null; from = $from }) }
Add-Text 'CLAUDE.md' $pointer
Add-Text '.claude/settings.json' $settingsText
Add-Copy 'scripts/hooks/guard_edits.ps1' $guard
Add-Copy 'scripts/read_feedback.ps1' $reader

# The worktrees' folder in .gitignore: a line added, never a line of the file changed.
$ignoreLine = '.claude/worktrees/'
$ignoreFile = Join-Path $folder '.gitignore'
$ignoreText = ''
if (Test-Path -LiteralPath $ignoreFile -PathType Leaf) { $ignoreText = [IO.File]::ReadAllText($ignoreFile, $utf8) }
$ignored = [bool] (@($ignoreText -split "\r?\n" | Where-Object { $_.Trim() -eq $ignoreLine -or $_.Trim() -eq '.claude/worktrees' }).Count)

if ($Preview) {
    foreach ($p in $plan) {
        if (Test-Path -LiteralPath (Join-Path $folder $p.rel)) { Write-Output ('kept -> {0}' -f $p.rel) } else { Write-Output ('would write -> {0}' -f $p.rel) }
    }
    if ($ignored) { Write-Output ('kept -> .gitignore ({0} already there)' -f $ignoreLine) } else { Write-Output ('would add -> .gitignore ({0})' -f $ignoreLine) }
    Write-Output 'nothing written'
    exit 0
}

foreach ($p in $plan) {
    $dest = Join-Path $folder $p.rel
    if (Test-Path -LiteralPath $dest) { Write-Output ('kept -> {0}' -f $p.rel); continue }
    [void] [IO.Directory]::CreateDirectory((Split-Path -Parent $dest))
    if ($null -ne $p.from) { Copy-Item -LiteralPath $p.from -Destination $dest } else { [IO.File]::WriteAllText($dest, $p.text, $utf8) }
    Write-Output ('wrote -> {0}' -f $p.rel)
}
if ($ignored) { Write-Output ('kept -> .gitignore ({0} already there)' -f $ignoreLine) }
else {
    $sep = ''
    if ($ignoreText.Length -and -not $ignoreText.EndsWith("`n")) { $sep = "`n" }
    [IO.File]::WriteAllText($ignoreFile, ($ignoreText + $sep + $ignoreLine + "`n"), $utf8)
    Write-Output ('added -> .gitignore ({0})' -f $ignoreLine)
}
Write-Output ('Claude Code added -> {0}' -f $folder)
exit 0
