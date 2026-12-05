<#
.SYNOPSIS
    The gate of this repository: the hooks' cases, the settings lint, the feedback reader's cases,
    the page's checks, the open's cases, the review report, the placeholders check, the history
    check, the disk's cases, the colours, the install's and the new project's cases, the three page checks (counts,
    paths, coverage), the lists' walk and the scripts' check, one exit code.

.DESCRIPTION
    The shape of the code repository's gate (one step at a time, the first red stops, the run's
    record in target/gate.json for the project page). Runs, in order:
      1. claude-code/hooks/test_hooks.ps1      (every case of the hooks; red on a non-zero exit)
      2. claude-code/lists/check-settings.ps1  (the lint of claude-code/lists/settings.user.json; red
                                               on a finding or a non-zero exit)
      3. claude-code/skills/feedback/scripts/test_read_feedback.ps1  (the feedback reader's cases over a
                                               temporary folder; red on a non-zero exit)
      4. page/test_page.ps1                    (the page's checks over fixtures under target/: the
                                               areas, the files left out, the rates, the colour
                                               check; red on a non-zero exit), then
                                               page/test_spend_record.ps1 (the spend record's
                                               cases over made-up transcripts under
                                               target/spend-test/; red on a non-zero exit)
      5. claude-code/skills/open/scripts/test_open.ps1  (the open script of /open over a made-up
                                               folder under target/open-test/, and no fixed folder
                                               in the five skills; red on a non-zero exit)
      6. method/checks/check_reviews.ps1 -Summary  (a report: the review line of every document;
                                               never red), then method/checks/test_reviews.ps1 (its
                                               cases, review_cases.json, over made-up repositories
                                               under target/; red on a non-zero exit)
      7. the placeholders                      (every file the kit exports, the replacements of
                                               start/placeholders.psd1 applied in memory: a
                                               watched name still there is red; nothing written)
      8. method/gate/test_history.ps1          (the history check's cases over made-up pages under
                                               target/history-test/, then check_history.ps1 over
                                               every markdown file the kit exports: no pass number,
                                               revision, date or quotation; red on one)
      9. claude-code/skills/disk/scripts/test_disk.ps1  (the branches and worktrees of disk.ps1 over made-up
                                               repositories under target/disk-test/: the report
                                               and the prune; red on a non-zero exit)
     10. method/gate/check_colours.ps1         (no colour literal in page/ outside the stylesheet's
                                               tokens; red on one; the extension's copies are held
                                               by its own repository's check)
     11. claude-code/install/test_install.ps1  (the install run from this repository and from a copy
                                               in a folder with a space, each into a made-up user
                                               folder under target/install-test/, never ~/.claude,
                                               red on a non-zero exit), then
                                               claude-code/install/test_new_project.ps1 (the new project's
                                               command on made-up folders under
                                               target/new-project-test/, the project's own gate
                                               run there; red on a non-zero exit)
     12. method/gate/test_pages.ps1 -Kind counts    (no literal count in a page: its cases under
                                               target/pages-test/, then check_pages.ps1; red on one)
     13. method/gate/test_pages.ps1 -Kind paths     (every backticked path of a page is there)
     14. method/gate/test_pages.ps1 -Kind coverage  (each CONTRACT's clauses have their rows in its
                                               VALIDATION, every step cited is there, none ticked)
     15. claude-code/lists/test_settings.ps1   (the lists' walk: the four copies of walk_sample.ps1
                                               under target/lists-walk/, each copy's own lint and
                                               the finding it names; red on a non-zero exit)
     16. method/gate/test_scripts.ps1          (every script read as Windows PowerShell 5.1 reads it and
                                               opening on its help block: its cases under
                                               target/scripts-test/, then check_scripts.ps1 over the
                                               repository's scripts; red on one finding)
    Steps 7, 8 and 12 to 14 read the files the kit exports (method/gate/pages_lib.ps1); in a
    repository made from the kit, which has no export, every text file but me/, target/ and vscode/.

    The record carries `tests`, one line built from what the counting steps print, in the shape
    "hooks <n> cases, settings <n> checks, feedback reader <n> checks, ..." (the numbers parsed,
    never typed).

.PARAMETER Quick
    Kept for the shape of the gate: here every step takes seconds, so -Quick skips nothing; the
    run is recorded as quick.

.PARAMETER Root
    Another checkout of this repository to run the gate on (a worktree): its own copies are
    called, its target/gate.json is written. Default: the repository this script sits in.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1 -Root .claude/worktrees/x

.NOTES
    Windows PowerShell 5.1 compatible. Exit code 0 = all green, 1 = the first failing step (its
    name is printed last).
#>
[CmdletBinding()]
param(
    [switch] $Quick,
    [string] $Root
)

$ErrorActionPreference = 'Continue'
# The script sits in method/gate/: the repository is two levels up.
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Root) { $repoRoot = (Resolve-Path -LiteralPath $Root).Path }
Set-Location $repoRoot

$script:steps = New-Object System.Collections.ArrayList
$script:captured = $null
$script:tests = [ordered]@{}
function Write-Gate {
    param([string] $State)
    $gate = [ordered]@{
        state   = $State
        at      = (Get-Date).ToString('yyyy-MM-dd HH:mm')
        seconds = [int][Math]::Round($total.Elapsed.TotalSeconds)
        quick   = [bool] $Quick
        steps   = @($script:steps)
    }
    # The counts of the counting steps as one line the project page prints: "hooks <n> cases, settings <n> checks, ...".
    if ($script:tests.Count) {
        $gate['tests'] = (@($script:tests.Keys | ForEach-Object { '{0} {1}' -f $_, $script:tests[$_] }) -join ', ')
    }
    $dir = Join-Path $repoRoot 'target'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    [IO.File]::WriteAllText((Join-Path $dir 'gate.json'), ($gate | ConvertTo-Json -Depth 4), (New-Object System.Text.UTF8Encoding($false)))
}

function Stop-Red {
    param([string] $Name, [string] $Why, [int] $Seconds)
    [void] $script:steps.Add([ordered]@{ name = $Name; state = 'red'; seconds = $Seconds })
    Write-Host ""
    Write-Host ("FAILED: {0} ({1}, {2:n0} s)" -f $Name, $Why, $Seconds) -ForegroundColor Red
    $total.Stop()
    Write-Gate -State 'red'
    exit 1
}

function Write-Banner {
    param([string] $Name, [string] $Line)
    Write-Host ""
    Write-Host ("=" * 78)
    Write-Host ("  {0}" -f $Name)
    Write-Host ("  > {0}" -f $Line)
    Write-Host ("=" * 78)
}

# One step = one script in its own process. `$LASTEXITCODE` is the verdict; with -Capture its
# printed lines are kept for the counts (and still shown).
function Invoke-Step {
    param(
        [string]   $Name,
        [string]   $Script,
        [string[]] $Arguments = @(),
        [switch]   $Capture
    )
    $all = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $Script) + $Arguments
    Write-Banner -Name $Name -Line ('powershell ' + ($all -join ' '))
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $script:captured = New-Object System.Collections.ArrayList
    if ($Capture) {
        & powershell @all 2>&1 | ForEach-Object { $t = "$_"; Write-Host $t; [void] $script:captured.Add($t) }
    } else {
        & powershell @all
    }
    $code = $LASTEXITCODE
    $sw.Stop()
    $seconds = [int][Math]::Round($sw.Elapsed.TotalSeconds)
    if ($code -ne 0) { Stop-Red -Name $Name -Why ('exit {0}' -f $code) -Seconds $seconds }
    [void] $script:steps.Add([ordered]@{ name = $Name; state = 'green'; seconds = $seconds })
    Write-Host ("ok: {0} ({1:n0} s)" -f $Name, $sw.Elapsed.TotalSeconds) -ForegroundColor Green
}

# A count off a captured line, or red when the line is not there.
function Read-Count {
    param([string] $Name, [string] $Pattern)
    foreach ($l in $script:captured) { if ($l -match $Pattern) { return [int] $Matches[1] } }
    $last = $script:steps[$script:steps.Count - 1]
    $script:steps.RemoveAt($script:steps.Count - 1)
    Stop-Red -Name $Name -Why 'its green line was not printed' -Seconds $last.seconds
}

# The files the kit exports from this repository: the keys of `$fromLorisse` in export-kit.ps1, read
# off the script's syntax tree (the script is never run); in a repository without the export (a copy
# made from the kit): every text file but me/, target/, .git/, vscode/, the license and the placeholders
# file itself. One reader for the gate and the page checks: pages_lib.ps1 (Get-KitFiles).
. (Join-Path $PSScriptRoot 'pages_lib.ps1')

# The placeholders step: every exported file's text, the replacements applied in memory, then every watched word looked for.
function Test-Placeholders {
    $name = 'placeholders (the kit''s files)'
    Write-Banner -Name $name -Line 'start/placeholders.psd1 over the $fromLorisse files of start/export-kit.ps1, in memory'
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    # The data file must parse and hold both keys: read as nothing, it would watch nothing and say ok
    # (a trailing comma makes it unreadable to PowerShell 5.1).
    $data = $null
    try { $data = Import-PowerShellDataFile -LiteralPath (Join-Path $repoRoot 'start\placeholders.psd1') -ErrorAction Stop }
    catch { $sw.Stop(); Stop-Red -Name $name -Why ('start/placeholders.psd1 does not parse: ' + $_.Exception.Message) -Seconds ([int] $sw.Elapsed.TotalSeconds) }
    if ($null -eq $data -or -not $data.ContainsKey('replace') -or -not $data.ContainsKey('watch')) {
        $sw.Stop(); Stop-Red -Name $name -Why 'start/placeholders.psd1 has no replace or no watch key' -Seconds ([int] $sw.Elapsed.TotalSeconds)
    }
    $files = @(Get-KitFiles $repoRoot)
    if (-not $files.Count) { $sw.Stop(); Stop-Red -Name $name -Why 'no $fromLorisse table in export-kit.ps1, and no file to read' -Seconds ([int] $sw.Elapsed.TotalSeconds) }
    $hits = @(); $read = 0
    foreach ($rel in $files) {
        $full = Join-Path $repoRoot $rel
        if (-not (Test-Path -LiteralPath $full)) { Write-Host ("  missing, skipped (as the export does): {0}" -f $rel); continue }
        $text = [IO.File]::ReadAllText($full)
        foreach ($pair in $data.replace) { $text = [regex]::Replace($text, [regex]::Escape($pair[0]), $pair[1], 'IgnoreCase') }
        $read++
        $lines = $text -split "`n"
        for ($i = 0; $i -lt $lines.Count; $i++) {
            foreach ($w in $data.watch) {
                if ($lines[$i].IndexOf($w, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $hits += ('  {0}:{1}: {2}: {3}' -f $rel, ($i + 1), $w, $lines[$i].Trim()) }
            }
        }
    }
    $sw.Stop()
    $seconds = [int][Math]::Round($sw.Elapsed.TotalSeconds)
    if ($hits.Count) {
        Write-Host 'STILL NAMED after the replacements:'
        $hits | ForEach-Object { Write-Host $_ }
        Stop-Red -Name $name -Why ('{0} watched name(s) left' -f $hits.Count) -Seconds $seconds
    }
    Write-Host ("placeholders: {0} files read, no watched name left" -f $read)
    [void] $script:steps.Add([ordered]@{ name = $name; state = 'green'; seconds = $seconds })
    Write-Host ("ok: {0} ({1:n0} s)" -f $name, $sw.Elapsed.TotalSeconds) -ForegroundColor Green
}

$total = [System.Diagnostics.Stopwatch]::StartNew()

Invoke-Step -Name 'hooks (test_hooks.ps1)' -Script (Join-Path $repoRoot 'claude-code\hooks\test_hooks.ps1') -Capture
$script:tests['hooks'] = ('{0} cases' -f (Read-Count -Name 'hooks (test_hooks.ps1)' -Pattern '^hooks: ALL GREEN \((\d+) cases\)'))

Invoke-Step -Name 'settings lint (check-settings.ps1)' -Script (Join-Path $repoRoot 'claude-code\lists\check-settings.ps1') -Capture
$script:tests['settings'] = ('{0} checks' -f (Read-Count -Name 'settings lint (check-settings.ps1)' -Pattern '^settings: (\d+) checks green'))

Invoke-Step -Name 'feedback reader (test_read_feedback.ps1)' -Script (Join-Path $repoRoot 'claude-code\skills\feedback\scripts\test_read_feedback.ps1') -Capture
$script:tests['feedback reader'] = ('{0} checks' -f (Read-Count -Name 'feedback reader (test_read_feedback.ps1)' -Pattern '^read_feedback: ALL GREEN \((\d+) checks\)'))

Invoke-Step -Name 'page (test_page.ps1)' -Script (Join-Path $repoRoot 'page\test_page.ps1') -Capture
$script:tests['page'] = ('{0} checks' -f (Read-Count -Name 'page (test_page.ps1)' -Pattern '^page: ALL GREEN \((\d+) checks\)'))

# The spend record's cases, part of the page's step: made-up transcripts under target/spend-test/.
Invoke-Step -Name 'spend record (test_spend_record.ps1)' -Script (Join-Path $repoRoot 'page\test_spend_record.ps1') -Capture
$script:tests['spend record'] = ('{0} cases' -f (Read-Count -Name 'spend record (test_spend_record.ps1)' -Pattern '^spend record: ALL GREEN \((\d+) cases\)'))

# The open of /open: the skill's open script over a made-up folder under target/open-test/.
Invoke-Step -Name 'open (test_open.ps1)' -Script (Join-Path $repoRoot 'claude-code\skills\open\scripts\test_open.ps1') -Capture
$script:tests['open'] = ('{0} cases' -f (Read-Count -Name 'open (test_open.ps1)' -Pattern '^open: ALL GREEN \((\d+) cases\)'))

# A report that never fails (method/README.md): which documents the owner has reviewed.
Invoke-Step -Name 'review report (check_reviews.ps1)' -Script (Join-Path $repoRoot 'method\checks\check_reviews.ps1') -Arguments @('-Summary')

# The review report's cases (method/checks/review_cases.json) over made-up repositories under target/.
Invoke-Step -Name 'review cases (test_reviews.ps1)' -Script (Join-Path $repoRoot 'method\checks\test_reviews.ps1') -Capture
$script:tests['review cases'] = ('{0} checks' -f (Read-Count -Name 'review cases (test_reviews.ps1)' -Pattern '^review cases: ALL GREEN \((\d+) checks\)'))

Test-Placeholders

# A shipped page carries no history (method/CONTRACT.md C-8.5): the check's cases, then the check over every exported page.
Invoke-Step -Name 'history (test_history.ps1, check_history.ps1)' -Script (Join-Path $repoRoot 'method\gate\test_history.ps1') -Arguments @('-Root', $repoRoot) -Capture
$script:tests['history'] = ('{0} cases' -f (Read-Count -Name 'history (test_history.ps1, check_history.ps1)' -Pattern '^history: ALL GREEN \((\d+) cases\)'))

# The branches and worktrees of /disk: the report and the prune over made-up repositories under target/disk-test/.
Invoke-Step -Name 'disk (test_disk.ps1)' -Script (Join-Path $repoRoot 'claude-code\skills\disk\scripts\test_disk.ps1') -Arguments @('-Root', $repoRoot) -Capture
$script:tests['disk'] = ('{0} cases' -f (Read-Count -Name 'disk (test_disk.ps1)' -Pattern '^disk: ALL GREEN \((\d+) cases\)'))

# The colours from the tokens: red on a literal in page/.
Invoke-Step -Name 'colours (check_colours.ps1)' -Script (Join-Path $repoRoot 'method\gate\check_colours.ps1')

# A clone in any folder: the install from here and from a copy in a folder with a space, into made-up user folders.
Invoke-Step -Name 'install (test_install.ps1)' -Script (Join-Path $repoRoot 'claude-code\install\test_install.ps1') -Capture
$script:tests['install'] = ('{0} cases' -f (Read-Count -Name 'install (test_install.ps1)' -Pattern '^install: ALL GREEN \((\d+) cases\)'))

# A new project on the method: the command on made-up folders under target/new-project-test/, the project's own gate run.
Invoke-Step -Name 'new project (test_new_project.ps1)' -Script (Join-Path $repoRoot 'claude-code\install\test_new_project.ps1') -Capture
$script:tests['new project'] = ('{0} cases' -f (Read-Count -Name 'new project (test_new_project.ps1)' -Pattern '^new project: ALL GREEN \((\d+) cases\)'))

# The pages stay true (method/CONTRACT.md section 6): no literal count, every path there, every clause covered.
foreach ($kind in 'counts', 'paths', 'coverage') {
    $name = 'pages: {0} (test_pages.ps1, check_pages.ps1)' -f $kind
    Invoke-Step -Name $name -Script (Join-Path $repoRoot 'method\gate\test_pages.ps1') -Arguments @('-Kind', $kind, '-Root', $repoRoot) -Capture
    $script:tests[('pages ' + $kind)] = ('{0} cases' -f (Read-Count -Name $name -Pattern ('^pages ' + $kind + ': ALL GREEN \((\d+) cases\)')))
}

# The lists' walk (claude-code/lists/CONTRACT.md C-4.14): the four copies under target/lists-walk/, each copy's lint and its finding.
Invoke-Step -Name 'lists walk (test_settings.ps1)' -Script (Join-Path $repoRoot 'claude-code\lists\test_settings.ps1') -Capture
$script:tests['lists walk'] = ('{0} cases' -f (Read-Count -Name 'lists walk (test_settings.ps1)' -Pattern '^lists walk: ALL GREEN \((\d+) cases\)'))

# Every script read as Windows PowerShell 5.1 reads it, on its help block (method/CONTRACT.md C-5.4): the cases, then the check.
Invoke-Step -Name 'scripts (test_scripts.ps1, check_scripts.ps1)' -Script (Join-Path $repoRoot 'method\gate\test_scripts.ps1') -Arguments @('-Root', $repoRoot) -Capture
$script:tests['scripts'] = ('{0} cases' -f (Read-Count -Name 'scripts (test_scripts.ps1, check_scripts.ps1)' -Pattern '^scripts cases: ALL GREEN \((\d+) cases\)'))


$total.Stop()
Write-Gate -State 'green'
Write-Host ""
Write-Host ("tests: {0}" -f (@($script:tests.Keys | ForEach-Object { '{0} {1}' -f $_, $script:tests[$_] }) -join ', '))
Write-Host ("ALL GREEN ({0:n0} s)" -f $total.Elapsed.TotalSeconds) -ForegroundColor Green
exit 0
