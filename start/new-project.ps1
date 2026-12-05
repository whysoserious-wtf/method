<#
.SYNOPSIS
    Makes a folder a project that follows the method: its table, the root's three pages, its dev guide,
    the method's copies, the edit guard wired and a gate, each where method/README.md ("In a project")
    puts it. A file already there is kept.

.DESCRIPTION
    Every piece is taken from the repository this script sits in, found from the script's own folder,
    at the moment it runs:
      status.yaml                 the method's head (method/status_header.yaml), one row for the root
                                  named -Name: stage design, edits open, the method's current revision
                                  (the revision: line of method/README.md), today's date
      README.md, CONTRACT.md,     the three templates of method/contract_spec.md, read from that page,
      VALIDATION.md               the part's name in place of <part>; the review line left as the
                                  template has it, for its writer to fill
      CLAUDE.md                   the dev guide: what to read first, the method and its revision, the
                                  review line and the notes, the gate, the passes, nothing pushed unasked
      docs/contract_spec.md       a copy of method/contract_spec.md
      docs/review_line.md         a copy of method/review_line.md
      scripts/                    a copy of each file of method/checks/ and of the feedback reader
                                  (claude-code/skills/feedback/scripts/read_feedback.ps1); comment_paths.txt
                                  with no path yet; verify.ps1, the gate (start/project/verify.ps1)
      scripts/hooks/guard_edits.ps1  a copy of claude-code/hooks/guard_edits.ps1, wired in .claude/settings.json
                                  before an edit and after it
      .gitignore, .gitattributes  target/ and .claude/worktrees/ ignored; line endings by git (text=auto)
    A file that is already there is never replaced: one line `kept -> <file>`. Each file written: one line
    `wrote -> <file>`. A folder that is not a git folder of its own is made one (git init). No commit, no
    remote, nothing written outside the folder. The last line is `project ready -> <folder>`.
    Refused, nothing written, one sentence saying what is expected: no folder, no name, a name that is no
    folder name, a folder that is a file, a piece of the method missing here.

.PARAMETER Path
    The project's folder, made when it does not exist. Relative to the current folder.

.PARAMETER Name
    The project's name: the table's row for the root and the name in the three pages. One folder name:
    letters, digits, dot, dash, underscore, starting on a letter or a digit.

.PARAMETER Preview
    Prints `would write -> <file>` for each file it would write (and `kept -> <file>` for each one there),
    writes nothing, and ends on `nothing written`.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File start/new-project.ps1 -Path ../my-project -Name my-project

.NOTES
    Windows PowerShell 5.1. No download. The source stays ASCII. Exit 0 when the project is ready (or the
    preview printed), 1 when refused.
#>
[CmdletBinding()]
param(
    [string] $Path,
    [string] $Name,
    [switch] $Preview
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\claude-code\hooks\repo_root.ps1')
# The script sits in start/: the repository is one level up.
$repo = Split-Path -Parent (Resolve-RealPath $PSScriptRoot)
$utf8 = New-Object System.Text.UTF8Encoding $false

function Stop-Refused([string] $why) {
    Write-Output ('refused: {0}; nothing written' -f $why)
    exit 1
}

# The inputs: a folder, and a name that is a folder name.
if (-not $Path -or -not $Path.Trim()) { Stop-Refused 'a folder is expected, -Path <folder>' }
if (-not $Name -or -not $Name.Trim()) { Stop-Refused 'a name is expected, -Name <name>, one folder name (letters, digits, dot, dash, underscore)' }
$reserved = '^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\..*)?$'
if ($Name -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$' -or $Name.EndsWith('.') -or $Name.Length -gt 64 -or $Name -match $reserved) {
    Stop-Refused ('the name "{0}" is no folder name: one folder name is expected, letters, digits, dot, dash, underscore, starting on a letter or a digit' -f $Name)
}
$full = $Path
if (-not [IO.Path]::IsPathRooted($full)) { $full = Join-Path (Get-Location).ProviderPath $full }
$folder = [IO.Path]::GetFullPath($full)
if ($folder.Length -gt 3) { $folder = $folder.TrimEnd('\', '/') }
if (Test-Path -LiteralPath $folder -PathType Leaf) { Stop-Refused ('{0} is a file: a folder is expected' -f $folder) }

# The method's pieces, read here and now.
$method = Join-Path $repo 'method'
$spec = Join-Path $method 'contract_spec.md'
$reviewLine = Join-Path $method 'review_line.md'
$header = Join-Path $method 'status_header.yaml'
$readme = Join-Path $method 'README.md'
$guard = Join-Path $repo 'claude-code\hooks\guard_edits.ps1'
$checks = Join-Path $method 'checks'
$reader = Join-Path $repo 'claude-code\skills\feedback\scripts\read_feedback.ps1'
$gate = Join-Path $PSScriptRoot 'project\verify.ps1'
foreach ($piece in @($spec, $reviewLine, $header, $readme, $guard, $reader, $gate)) {
    if (-not (Test-Path -LiteralPath $piece -PathType Leaf)) { Stop-Refused ('the method''s piece {0} is not here' -f $piece) }
}
$checkFiles = @()
if (Test-Path -LiteralPath $checks -PathType Container) { $checkFiles = @(Get-ChildItem -LiteralPath $checks -File | Sort-Object Name) }
if (-not $checkFiles.Count) { Stop-Refused ('the method''s checks are not in {0}' -f $checks) }

$found = [regex]::Match([IO.File]::ReadAllText($readme, $utf8), '(?m)^revision:\s*(r\d+)')
if (-not $found.Success) { Stop-Refused ('no revision: line in {0}' -f $readme) }
$revision = $found.Groups[1].Value
$today = (Get-Date).ToString('yyyy-MM-dd')

# A template of the contract spec: the fenced block under the heading `## <page>.md ... template`.
function Get-Template([string[]] $lines, [string] $page) {
    $head = '^##\s+' + [regex]::Escape($page) + '\.md\s.*\btemplate\s*$'
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -notmatch $head) { continue }
        for ($j = $i + 1; $j -lt $lines.Count; $j++) {
            if ($lines[$j] -match '^(`{3,})markdown\s*$') {
                $fence = $Matches[1]
                $body = New-Object System.Collections.ArrayList
                for ($k = $j + 1; $k -lt $lines.Count; $k++) {
                    if ($lines[$k].TrimEnd() -ceq $fence) { return , @($body) }
                    [void] $body.Add($lines[$k])
                }
                return $null
            }
            if ($lines[$j] -match '^##\s') { return $null }
        }
    }
    return $null
}
$specLines = [IO.File]::ReadAllText($spec, $utf8) -split "\r?\n"
$pages = [ordered]@{}
foreach ($page in 'README', 'CONTRACT', 'VALIDATION') {
    $t = Get-Template $specLines $page
    if (-not $t) { Stop-Refused ('no {0}.md template found in {1}' -f $page, $spec) }
    $pages[$page] = ((@($t | ForEach-Object { $_.Replace('<part>', $Name) }) -join "`n") + "`n")
}

# The table: the method's head, its placeholder rows replaced by the root's row.
$headLines = [IO.File]::ReadAllText($header, $utf8) -split "\r?\n"
if ($headLines.Count -and $headLines[-1] -eq '') { $headLines = $headLines[0..($headLines.Count - 2)] }
$at = [Array]::IndexOf($headLines, 'parts:')
if ($at -lt 0) { Stop-Refused ('no parts: line in {0}' -f $header) }
$row = '  {0}: {{ stage: design, edits: open, next: "the root''s three pages written", changed: {1}, path: ., method: {2} }}' -f $Name, $today, $revision
$tableLines = New-Object System.Collections.ArrayList
for ($i = 0; $i -le $at; $i++) { [void] $tableLines.Add($headLines[$i]) }
$i = $at + 1
while ($i -lt $headLines.Count -and $headLines[$i] -match '^\s+#') { $i++ }
[void] $tableLines.Add('  # design: being built, nothing is frozen')
[void] $tableLines.Add($row)
for (; $i -lt $headLines.Count; $i++) { [void] $tableLines.Add($headLines[$i]) }
$tableText = (@($tableLines) -join "`n") + "`n"

# The dev guide.
$guide = @(
    ('# {0}: how to work here' -f $Name),
    '',
    'What this repository is, in one line: its owner writes it here.',
    '',
    '## Read first',
    '',
    '`status.yaml` (the table: one row per part, what comes next), then the three pages of the part you touch: README, CONTRACT, VALIDATION. The root''s three pages are the project as a person meets it.',
    '',
    '## The rules',
    '',
    ('- **The method**: this repository follows the method''s revision {0}. A part is a folder with README, CONTRACT, VALIDATION on top, written by `docs/contract_spec.md`; `status.yaml` is the table, and its `edits` column is enforced on every edit by `scripts/hooks/guard_edits.ps1`, wired in `.claude/settings.json`. The method''s copies (`docs/contract_spec.md`, `docs/review_line.md`, the method''s scripts in `scripts/`, the edit guard, the comment lines of `status.yaml`) are compared by the gate; a copy that differs is ported from the method, never mended here.' -f $revision),
    ('- **The review line**: under every page''s title, `> written by <who> <date> {0} reviewed by the owner: <not yet, or his date and his word>`, as `docs/review_line.md` says. Only the owner writes his mark.' -f [char] 0x00B7),
    '- **The notes**: a `// ` line of the owner''s in a page is a note; the answer goes right under it on a `// agent: ` line, the two one thread, his never removed; `// ok` under the answer is his go.',
    '- **The gate**: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1` at the repository root, its last line `green` before any commit. The project''s own checks go at the place marked in it.',
    '- **A pass** works in its own worktree, `.claude/worktrees/<name>` inside this repository, on its branch `agent/<name>`, one part at a time, and commits once when the gate is green. At the merge its worktree is removed and its branch deleted.',
    '- **Nothing is pushed** without the owner''s word.',
    '- **Scripts**: plain ASCII, a help block on top.',
    '- No name of a person or of a company, no address in anything written here. "Another user", never "colleague".'
)
$guideText = ($guide -join "`n") + "`n"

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

# What the project holds, in order: a text written, or a file copied whole.
$plan = New-Object System.Collections.ArrayList
function Add-Text([string] $rel, [string] $text) { [void] $plan.Add([pscustomobject]@{ rel = $rel; text = $text; from = $null }) }
function Add-Copy([string] $rel, [string] $from) { [void] $plan.Add([pscustomobject]@{ rel = $rel; text = $null; from = $from }) }
Add-Text 'status.yaml' $tableText
Add-Text 'README.md' $pages['README']
Add-Text 'CONTRACT.md' $pages['CONTRACT']
Add-Text 'VALIDATION.md' $pages['VALIDATION']
Add-Text 'CLAUDE.md' $guideText
Add-Copy 'docs/contract_spec.md' $spec
Add-Copy 'docs/review_line.md' $reviewLine
foreach ($f in $checkFiles) { Add-Copy ('scripts/' + $f.Name) $f.FullName }
Add-Copy 'scripts/read_feedback.ps1' $reader
Add-Text 'scripts/comment_paths.txt' "# The paths the short-comment rule sweeps beside the table's parts (scripts/check_comments.ps1), one a line.`n"
Add-Copy 'scripts/hooks/guard_edits.ps1' $guard
Add-Text '.claude/settings.json' $settingsText
Add-Copy 'scripts/verify.ps1' $gate
Add-Text '.gitignore' "target/`n.claude/worktrees/`n"
Add-Text '.gitattributes' "# Line endings travel with the repository, not with a machine's git settings.`n* text=auto`n"

# A git folder of its own: the folder is the top of its own repository, not a folder inside another.
$ownGit = $false
if (Test-Path -LiteralPath $folder -PathType Container) {
    $ErrorActionPreference = 'Continue'
    $top = & git -C $folder rev-parse --show-toplevel 2>$null
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($code -eq 0 -and $top) {
        $topReal = Resolve-RealPath ([string] $top).Replace('/', '\')
        $ownGit = [string]::Equals($topReal, (Resolve-RealPath $folder), [StringComparison]::OrdinalIgnoreCase)
    }
}

if ($Preview) {
    if (-not $ownGit) { Write-Output ('would make a git folder -> {0}' -f $folder) }
    foreach ($p in $plan) {
        if (Test-Path -LiteralPath (Join-Path $folder $p.rel)) { Write-Output ('kept -> {0}' -f $p.rel) } else { Write-Output ('would write -> {0}' -f $p.rel) }
    }
    Write-Output 'nothing written'
    exit 0
}

[void] [IO.Directory]::CreateDirectory($folder)
if (-not $ownGit) {
    $ErrorActionPreference = 'Continue'
    $null = & git -C $folder init -q 2>&1
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($code -ne 0) { Write-Output ('failed: git init in {0} (exit {1})' -f $folder, $code); exit 1 }
    Write-Output ('made a git folder -> {0}' -f $folder)
}
foreach ($p in $plan) {
    $dest = Join-Path $folder $p.rel
    if (Test-Path -LiteralPath $dest) { Write-Output ('kept -> {0}' -f $p.rel); continue }
    [void] [IO.Directory]::CreateDirectory((Split-Path -Parent $dest))
    if ($null -ne $p.from) { Copy-Item -LiteralPath $p.from -Destination $dest } else { [IO.File]::WriteAllText($dest, $p.text, $utf8) }
    Write-Output ('wrote -> {0}' -f $p.rel)
}
Write-Output ('project ready -> {0}' -f $folder)
exit 0
