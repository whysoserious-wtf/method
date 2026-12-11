<#
.SYNOPSIS
    The new project's cases, written under target/ only: start/new-project.ps1 run on made-up folders, the project
    it makes read back, and that project's own gate run. Whole, or one slice of its groups.

.DESCRIPTION
    Each case runs the command in its own process, on a folder made for it. The cases come in groups, each on its
    own folders and reading nothing another group writes, so a slice runs some groups and its cases are the same:
      a        an empty folder: every piece in its place, the copies the method's to the byte (the contract
               spec and the review line among them), the agent's reading order in AGENTS.md, no file of
               any one agent's tool; the project's own gate run right after (METHOD_REPO set to this
               repository): green, every copy the same, the three pages never reviewed; then a copy that
               differs and a machine without the method's folder, each a note and the gate still green;
               a second run keeps every file to the byte; no commit, no remote, its own git folder
      e        a part cut in pages added to a new project: its gate green, each page held against its own
               validation; then a page opening on 1 to 3, the frame citing its pages' steps and a page citing
               the frame's and another page's: still green; then a page's clause with no row, a step outside its
               hundred, a section outside its ten, a section 4, two pages sharing a ten, a page with no README,
               one with no validation, a root step of 100 and a step cited in the hundred of no subject: its gate
               red, each named
      b        a folder with a table and a README of its own: both kept to the byte, the rest added
      cd       the preview: on a folder that is not there, and on one with a file of its own
      source   a folder beside the project with a file in it, compared before and after; a copy of the pieces
               the command reads (method/, the command and start/project/, no folder of a tool's half), its
               contract spec's template and its revision changed: the project made from it carries both (the
               templates are read at run time), and the copy is the same after
      refused  no folder, no name, names that are no folder names: refused, nothing written
    Whole, the folders are under target/new-project-test/; a slice's under target/new-project-test-<k>-of-<n>/. A
    slice prints which groups it ran: `slice <k> of <n>: <groups> (of <every group>)`, the groups dealt in turn
    (the first to slice 1, the second to slice 2, and so on), so the slices of one <n> run each group once.
    Ends on `new project: ALL GREEN (<n> cases)`, or the cases that failed and exit 1. Each clause's count is
    printed above the last line.

.PARAMETER Slice
    The slice to run, from 1 to -Of. With -Of; without both, every group runs.

.PARAMETER Of
    How many slices the groups are dealt into.

.PARAMETER Keep
    Leaves the run's folder in place at the end, to read what was written; the next run removes it.

.NOTES
    Windows PowerShell 5.1. Writes under its folder of target/ only.
#>
param([int] $Slice = 0, [int] $Of = 0, [switch] $Keep)
$ErrorActionPreference = 'Stop'
# The script sits in start/: the repository is one level up.
$repo = Split-Path -Parent ([IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\'))
if (($Slice -or $Of) -and -not ($Slice -ge 1 -and $Of -ge 1 -and $Slice -le $Of)) {
    Write-Output ('new project: -Slice {0} -Of {1}: a slice is from 1 to -Of, both given; nothing run' -f $Slice, $Of)
    exit 1
}
$base = Join-Path $repo 'target\new-project-test'
if ($Of) { $base = Join-Path $repo ('target\new-project-test-{0}-of-{1}' -f $Slice, $Of) }
$command = Join-Path $repo 'start\new-project.ps1'
$utf8 = New-Object System.Text.UTF8Encoding $false
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
[void] [IO.Directory]::CreateDirectory($base)

$script:cases = 0
$script:failed = @()
$script:byClause = [ordered]@{}
function Case([string] $clause, [string] $name, [bool] $ok) {
    $script:cases++
    if (-not $script:byClause.Contains($clause)) { $script:byClause[$clause] = 0 }
    $script:byClause[$clause]++
    if (-not $ok) { $script:failed += ($clause + ' ' + $name); Write-Output ('  FAIL: {0} {1}' -f $clause, $name) }
}
function Invoke-Ps([string] $file, [string[]] $more) {
    $ErrorActionPreference = 'Continue'
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $file @more 2>&1
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}
function New-Project($folder, $name, [string[]] $more = @(), [string] $from = $command) {
    $a = @()
    if ($null -ne $folder) { $a += @('-Path', $folder) }
    if ($null -ne $name) { $a += @('-Name', $name) }
    return Invoke-Ps $from ($a + $more)
}
function Get-Last([object[]] $lines) { return (@($lines | Where-Object { "$_".Trim() }) | Select-Object -Last 1) }
# Every file under a folder, its bytes and its time; .git left out unless asked.
function Get-Snapshot([string] $dir, [string] $skip = '') {
    if (-not (Test-Path -LiteralPath $dir)) { return @() }
    $top = (Resolve-Path -LiteralPath $dir).Path.TrimEnd('\')
    return @(Get-ChildItem -LiteralPath $top -Recurse -File -Force | ForEach-Object {
        $rel = $_.FullName.Substring($top.Length + 1)
        if ($rel -match '^(\.git|target)(\\|$)') { return }
        if ($skip -and ($rel -eq $skip -or $rel.StartsWith($skip + '\'))) { return }
        '{0} {1} {2}' -f $rel, (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash, $_.LastWriteTimeUtc.Ticks
    } | Sort-Object)
}
function Same-Bytes([string] $a, [string] $b) {
    if (-not (Test-Path -LiteralPath $a) -or -not (Test-Path -LiteralPath $b)) { return $false }
    return (Get-FileHash -LiteralPath $a -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash
}
function Read-Text([string] $path) {
    if (-not (Test-Path -LiteralPath $path)) { return '' }
    return [IO.File]::ReadAllText($path, $utf8).Replace("`r`n", "`n")
}
function Invoke-Git([string] $dir, [string[]] $a) {
    $ErrorActionPreference = 'Continue'
    $out = & git -C $dir @a 2>$null
    return [pscustomobject] @{ code = $LASTEXITCODE; lines = @($out | ForEach-Object { "$_" }) }
}

$checkNames = @(Get-ChildItem -LiteralPath (Join-Path $repo 'method\checks') -File | ForEach-Object { 'scripts/' + $_.Name })
$expected = @('status.yaml', 'README.md', 'CONTRACT.md', 'VALIDATION.md', 'AGENTS.md', 'docs/contract_spec.md', 'docs/review_line.md') + $checkNames + @('scripts/comment_paths.txt', 'scripts/verify.ps1', '.gitignore', '.gitattributes')
# The files of one agent's tool, none of which a new project holds: that tool adds them by its own step.
$toolFiles = @('CLAUDE.md', '.claude/settings.json', 'scripts/hooks/guard_edits.ps1', 'scripts/read_feedback.ps1')
$revision = [regex]::Match((Read-Text (Join-Path $repo 'method\README.md')), '(?m)^revision:\s*(r\d+)').Groups[1].Value
$today = (Get-Date).ToString('yyyy-MM-dd')
# METHOD_REPO as the caller had it: put back after each run of a project's gate.
$was = $env:METHOD_REPO

$groups = [ordered]@{}

# ---- a: an empty folder ----
$groups['a'] = {
$a = Join-Path $base 'a'
$r = New-Project $a 'sample'
$fileLines = @($r.lines | Where-Object { $_ -match '^(wrote|kept) -> ' })
Case 'C-4.1' 'an empty folder: exit 0, the last line project ready with the folder' ($r.code -eq 0 -and (Get-Last $r.lines) -eq ('project ready -> ' + $a))
if ($r.code -ne 0) { $r.lines | Select-Object -First 12 | ForEach-Object { '    ' + $_ } }
$missing = @($expected | Where-Object { -not (Test-Path -LiteralPath (Join-Path $a $_) -PathType Leaf) })
$wrote = @($expected | Where-Object { $r.lines -contains ('wrote -> ' + $_) })
Case 'C-4.1' 'every piece in its place, one wrote line each and no other file line' ($missing.Count -eq 0 -and $wrote.Count -eq $expected.Count -and $fileLines.Count -eq $expected.Count)
$copies = [ordered]@{ 'docs/contract_spec.md' = 'method\contract_spec.md'; 'docs/review_line.md' = 'method\review_line.md'; 'scripts/verify.ps1' = 'start\project\verify.ps1' }
foreach ($n in $checkNames) { $copies[$n] = 'method\checks\' + $n.Substring('scripts/'.Length) }
$off = @($copies.Keys | Where-Object { -not (Same-Bytes (Join-Path $a $_) (Join-Path $repo $copies[$_])) })
Case 'C-4.1' 'the copies and the gate the same bytes as their source' ($off.Count -eq 0)
$tool = @($toolFiles | Where-Object { Test-Path -LiteralPath (Join-Path $a $_) }) + @(Get-ChildItem -LiteralPath $a -Recurse -File -Force | Where-Object { $_.FullName.Substring($a.Length) -match '[\\/]\.claude[\\/]' } | ForEach-Object { $_.Name })
Case 'C-4.1' 'no file of one agent''s tool: no CLAUDE.md, no .claude/ folder, no edit guard, no feedback reader' ($tool.Count -eq 0)
$ignore = @((Read-Text (Join-Path $a '.gitignore')) -split "`n" | Where-Object { $_ })
$attrs = Read-Text (Join-Path $a '.gitattributes')
$paths = @((Read-Text (Join-Path $a 'scripts\comment_paths.txt')) -split "`n" | ForEach-Object { ($_ -replace '#.*$', '').Trim() } | Where-Object { $_ })
Case 'C-4.1' '.gitignore holds target/ and no folder of a tool, .gitattributes text=auto, comment_paths.txt no path' ($ignore -contains 'target/' -and -not ($ignore -match '\.claude') -and $attrs -match '(?m)^\* text=auto$' -and $paths.Count -eq 0)
$guide = Read-Text (Join-Path $a 'AGENTS.md')
$said = @('status.yaml', ('revision ' + $revision), 'docs/contract_spec.md', 'reviewed by the owner:', '// agent: ', 'scripts/verify.ps1', 'agent/<name>', 'pushed')
$notSaid = @($said | Where-Object { $guide.IndexOf($_) -lt 0 })
Case 'C-4.1' 'the agent''s reading order in AGENTS.md: read first, the method and its revision, the review line, the notes, the gate, the passes, nothing pushed; no word of one tool' ($notSaid.Count -eq 0 -and $guide.StartsWith('# sample: ') -and $guide -notmatch '(?i)claude|\.claude')

# The project's own gate, right after, the copies compared with this repository.
$env:METHOD_REPO = $repo
$g = Invoke-Ps (Join-Path $a 'scripts\verify.ps1') @()
$m = Invoke-Ps (Join-Path $a 'scripts\check_method.ps1') @()
if ($null -eq $was) { Remove-Item Env:METHOD_REPO -ErrorAction SilentlyContinue } else { $env:METHOD_REPO = $was }
Case 'C-4.2' 'the new project''s gate right after: exit 0, its last line green' ($g.code -eq 0 -and (Get-Last $g.lines) -eq 'green')
if ($g.code -ne 0) { $g.lines | ForEach-Object { '    ' + $_ } }
$rows = @($m.lines | Where-Object { $_ -match '^\S+\s{2,}\S' -and $_ -notmatch '^method ' })
Case 'C-4.2' 'its copies check says every copy the same' ($rows.Count -ge 6 -and @($rows | Where-Object { $_ -notmatch '\ssame$' }).Count -eq 0 -and @($g.lines | Where-Object { $_ -match '^ok\s+method copies: .* 0 differs, 0 missing here, 0 missing in the method' }).Count -eq 1)
$rep = Invoke-Ps (Join-Path $a 'scripts\check_reviews.ps1') @()
$never = @('README.md', 'CONTRACT.md', 'VALIDATION.md' | Where-Object { $n = $_; @($rep.lines | Where-Object { $_ -match ('^' + [regex]::Escape($n) + '\s+never reviewed') }).Count -eq 1 })
Case 'C-4.2' 'the three pages carry their review line, never reviewed' ($never.Count -eq 3)

# The copies check never turns the project's gate red: a copy that differs, then a machine without the method's
# folder, each a note on its line, the gate still green. The copy is put back as it was after.
$copyFile = Join-Path $a 'docs\review_line.md'
$copyBytes = [IO.File]::ReadAllBytes($copyFile)
[IO.File]::AppendAllText($copyFile, "a line of the project's own`n", $utf8)
$env:METHOD_REPO = $repo
$gd = Invoke-Ps (Join-Path $a 'scripts\verify.ps1') @()
$env:METHOD_REPO = Join-Path $base 'no-method-here'
$gn = Invoke-Ps (Join-Path $a 'scripts\verify.ps1') @()
if ($null -eq $was) { Remove-Item Env:METHOD_REPO -ErrorAction SilentlyContinue } else { $env:METHOD_REPO = $was }
[IO.File]::WriteAllBytes($copyFile, $copyBytes)
Case 'C-4.2' 'a copy that differs: a note on the copies'' line, the gate still green' ($gd.code -eq 0 -and (Get-Last $gd.lines) -eq 'green' -and @($gd.lines | Where-Object { $_ -match '^note\s+method copies: .*1 differs.*noted, not red' }).Count -eq 1)
Case 'C-4.2' 'a machine without the method''s folder: a note on the copies'' line, the gate still green' ($gn.code -eq 0 -and (Get-Last $gn.lines) -eq 'green' -and @($gn.lines | Where-Object { $_ -match '^note\s+method copies: method: no canonical folder' }).Count -eq 1)

# The table and the three pages.
$headLines = @((Read-Text (Join-Path $repo 'method\status_header.yaml')) -split "`n" | Where-Object { $_ -match '^#' })
$table = Read-Text (Join-Path $a 'status.yaml')
$tableHead = @($table -split "`n" | Where-Object { $_ -match '^#' })
Case 'C-4.3' 'the table''s comment lines are the method''s head' (($headLines -join "`n") -ceq ($tableHead -join "`n"))
$rowLines = @($table -split "`n" | Where-Object { $_ -match '^\s+[A-Za-z0-9_.-]+:\s*\{' })
$row = if ($rowLines.Count -eq 1) { $rowLines[0] } else { '' }
Case 'C-4.3' 'one row, for the root named sample: design, open, the method''s current revision, today' ($row -match '^\s+sample:\s*\{' -and $row -match 'stage: design' -and $row -match 'edits: open' -and $row -match 'path: \.[,\s]' -and $row -match ('method: ' + $revision + '\b') -and $row -match ('changed: ' + $today))
$pageChecks = [ordered]@{
    'README.md'     = @('# sample ', '## The words', '## The folder layout', '## The flow', '## The API', '## Chosen, not promised', 'sample/')
    'CONTRACT.md'   = @('# sample ', '## 1. Role', '## 2. Does and does not', 'Does not:', '## 3. Depends on', '- **C-4.1**', 'Wanted, not promised yet')
    'VALIDATION.md' = @('# sample ', '| Last run | Where it stands | Waiting on |', '## Before you start', '- [ ] **H-1**', '## For the gate: one row a promise', '| C-4.1 |', '## Run log')
}
$bad = @()
foreach ($p in $pageChecks.Keys) {
    $t = Read-Text (Join-Path $a $p)
    foreach ($w in $pageChecks[$p]) { if ($t.IndexOf($w) -lt 0) { $bad += ($p + ': ' + $w) } }
    if ($t.IndexOf('<part>') -ge 0) { $bad += ($p + ': <part> left') }
    if ($t -notmatch '(?m)^> written by <who> <date> .* reviewed by the owner: not yet$') { $bad += ($p + ': review line') }
}
Case 'C-4.3' 'the three pages: the name in place, the templates'' sections, the review line as the template has it' ($bad.Count -eq 0)
if ($bad.Count) { $bad | ForEach-Object { '    ' + $_ } }

# A second run keeps every file to the byte.
$before = Get-Snapshot $a
Start-Sleep -Milliseconds 50
$r2 = New-Project $a 'sample'
$kept = @($expected | Where-Object { $r2.lines -contains ('kept -> ' + $_) })
Case 'C-4.4' 'a second run: one kept line a file, no wrote line' ($r2.code -eq 0 -and $kept.Count -eq $expected.Count -and @($r2.lines | Where-Object { $_ -match '^wrote -> ' }).Count -eq 0 -and (Get-Last $r2.lines) -eq ('project ready -> ' + $a))
Case 'C-4.4' 'a second run: no byte and no time changed' ((($before -join "`n") -ceq ((Get-Snapshot $a) -join "`n")) -and $before.Count -eq $expected.Count)

# No commit, no remote, a git folder of its own.
$head = Invoke-Git $a @('rev-parse', '--verify', '-q', 'HEAD')
$remote = Invoke-Git $a @('remote')
$topA = Invoke-Git $a @('rev-parse', '--show-toplevel')
Case 'C-4.6' 'no commit, no remote' ($head.code -ne 0 -and $remote.lines.Count -eq 0)
Case 'C-4.6' 'a folder inside another repository, not under git of its own: made its own git folder' ((Test-Path -LiteralPath (Join-Path $a '.git')) -and $topA.code -eq 0 -and ([string] $topA.lines[0]).Replace('/', '\') -ieq $a -and @($r.lines | Where-Object { $_ -match '^made a git folder -> ' }).Count -eq 1)
}

# ---- e: a part cut in pages, the project's own gate on it: green as written, then red on each fault, named ----
$groups['e'] = {
function Write-Page([string] $dir, [string] $rel, [string] $text) {
    $full = Join-Path $dir $rel
    [void] [IO.Directory]::CreateDirectory((Split-Path -Parent $full))
    [IO.File]::WriteAllText($full, $text, $utf8)
}
function Write-Cut([string] $dir) {
    [IO.File]::AppendAllText((Join-Path $dir 'status.yaml'), "  cut: { stage: design, edits: open, path: cut }`n", $utf8)
    Write-Page $dir 'cut/README.md' "# cut`n"
    Write-Page $dir 'cut/CONTRACT.md' "# cut`n`n## 1. Role`n`nThe frame: its pages below.`n"
    Write-Page $dir 'cut/VALIDATION.md' "# cut`n`n- [ ] **H-001** The part as a whole.`n"
    foreach ($pg in @(@('reading', 1), @('writing', 2))) {
        Write-Page $dir ('cut/specifications/{0}/README.md' -f $pg[0]) "# a page`n"
        Write-Page $dir ('cut/specifications/{0}/CONTRACT.md' -f $pg[0]) ("# a page`n`n## {0}0. Role`n`nOne subject.`n`n## {0}1. A theme`n`n- **C-{0}1.1** One promise.`n- **C-{0}1.2** Another.`n" -f $pg[1])
        Write-Page $dir ('cut/specifications/{0}/VALIDATION.md' -f $pg[0]) ("# a page`n`n- [ ] **H-{0}01** A step.`n`n| Clause | By hand |`n|---|---|`n| C-{0}1.1 | H-{0}01 |`n| C-{0}1.2 | H-{0}01 |`n" -f $pg[1])
    }
}
$e = Join-Path $base 'e'
$re = New-Project $e 'sample'
Write-Cut $e
$env:METHOD_REPO = $repo
$ge = Invoke-Ps (Join-Path $e 'scripts\verify.ps1') @()
if ($null -eq $was) { Remove-Item Env:METHOD_REPO -ErrorAction SilentlyContinue } else { $env:METHOD_REPO = $was }
Case 'C-4.2' 'a part cut in pages, each page held against its own validation: the clauses ok, the gate green' ($re.code -eq 0 -and $ge.code -eq 0 -and (Get-Last $ge.lines) -eq 'green' -and @($ge.lines | Where-Object { $_ -match '^ok\s+clauses: \d+ clause\(s\), one row each' }).Count -eq 1)
if ($ge.code -ne 0) { $ge.lines | ForEach-Object { '    ' + $_ } }
# a page opening on 1 to 3 (reading), the frame's table citing its pages' steps, a page citing a step of the frame and
# one of another page (writing): still green
Write-Page $e 'cut/VALIDATION.md' "# cut`n`n- [ ] **H-001** The part as a whole.`n`n| Page | Its steps | Its validation |`n|---|---|---|`n| reading | H-101 | specifications/reading/VALIDATION.md |`n| writing | H-201 | specifications/writing/VALIDATION.md |`n"
Write-Page $e 'cut/specifications/reading/CONTRACT.md' "# a page`n`n## 1. Role`n`nOne subject.`n`n## 2. Does and does not`n`nDoes:`n- one thing.`n`n## 3. Depends on`n`nNothing.`n`n## 11. A theme`n`n- **C-11.1** One promise.`n- **C-11.2** Another.`n"
Write-Page $e 'cut/specifications/writing/VALIDATION.md' "# a page`n`n- [ ] **H-201** A step.`n`n| Clause | By hand |`n|---|---|`n| C-21.1 | H-001 |`n| C-21.2 | H-201, H-101 |`n"
$env:METHOD_REPO = $repo
$gc = Invoke-Ps (Join-Path $e 'scripts\verify.ps1') @()
if ($null -eq $was) { Remove-Item Env:METHOD_REPO -ErrorAction SilentlyContinue } else { $env:METHOD_REPO = $was }
Case 'C-4.2' 'a page opening on 1 to 3, the frame citing its pages'' steps, a page citing the frame''s and another''s: the gate green' ($gc.code -eq 0 -and (Get-Last $gc.lines) -eq 'green' -and @($gc.lines | Where-Object { $_ -match '^ok\s+clauses: \d+ clause\(s\), one row each' }).Count -eq 1)
if ($gc.code -ne 0) { $gc.lines | ForEach-Object { '    ' + $_ } }
# the faults: a page's clause with no row and a step outside its hundred (reading); a section leaving its ten, the ten
# of reading shared, no README (writing); no validation (third); a root step of 100
Write-Page $e 'cut/VALIDATION.md' "# cut`n`n- [ ] **H-101** The part as a whole.`n"
Write-Page $e 'cut/specifications/reading/VALIDATION.md' "# a page`n`n- [ ] **H-301** A step.`n`n| Clause | By hand |`n|---|---|`n| C-11.1 | H-301 |`n"
Write-Page $e 'cut/specifications/writing/CONTRACT.md' "# a page`n`n## 10. Role`n`nOne subject.`n`n## 31. A theme`n`n- **C-31.1** One promise.`n"
Write-Page $e 'cut/specifications/writing/VALIDATION.md' "# a page`n`n- [ ] **H-101** A step.`n`n| Clause | By hand |`n|---|---|`n| C-31.1 | H-101 |`n"
Remove-Item -LiteralPath (Join-Path $e 'cut/specifications/writing/README.md') -Force
Write-Page $e 'cut/specifications/third/README.md' "# a page`n"
Write-Page $e 'cut/specifications/third/CONTRACT.md' "# a page`n`n## 40. Role`n`nOne subject.`n`n## 4. A theme`n`nNone.`n`n## 41. A theme`n`n- **C-41.1** One promise.`n"
$env:METHOD_REPO = $repo
$gr = Invoke-Ps (Join-Path $e 'scripts\verify.ps1') @()
if ($null -eq $was) { Remove-Item Env:METHOD_REPO -ErrorAction SilentlyContinue } else { $env:METHOD_REPO = $was }
$wantRed = @(
    'cut/specifications/reading/CONTRACT.md C-11.2: 0 row(s)',
    'cut/specifications/reading/VALIDATION.md: H-301 outside its hundred (100 to 199)',
    'cut/specifications/writing/CONTRACT.md: section 31 outside its ten (10 to 19)',
    'cut/specifications/reading, cut/specifications/writing: two pages share the ten 10 to 19',
    'cut/specifications/writing: no README.md beside its contract',
    'cut/specifications/third: no VALIDATION.md beside its contract',
    'cut/VALIDATION.md: H-101 of the part as a whole numbered 100 or over',
    'cut/specifications/third/CONTRACT.md: section 4 outside its ten (40 to 49)',
    'cut/specifications/reading/VALIDATION.md: H-301 cited in the hundred of no subject (300 to 399)')
$notSaid = @($wantRed | Where-Object { $w = $_; @($gr.lines | Where-Object { $_.Trim() -ceq $w }).Count -ne 1 })
Case 'C-4.2' 'a part cut in pages with its faults: the clauses red, each fault named on its line' ($gr.code -eq 1 -and (Get-Last $gr.lines) -eq 'red' -and @($gr.lines | Where-Object { $_ -match '^red\s+clauses: ' }).Count -eq 1 -and $notSaid.Count -eq 0)
if ($notSaid.Count) { $notSaid | ForEach-Object { '    not said: ' + $_ }; $gr.lines | ForEach-Object { '    ' + $_ } }
}

# ---- b: a folder with a table and a README of its own ----
$groups['b'] = {
$b = Join-Path $base 'b'
[void] [IO.Directory]::CreateDirectory($b)
$ownTable = "# a table of its own`nparts:`n  mine: { stage: test, edits: ask, path: src }`n"
[IO.File]::WriteAllText((Join-Path $b 'status.yaml'), $ownTable, $utf8)
[IO.File]::WriteAllText((Join-Path $b 'README.md'), "# mine`n", $utf8)
$tableBefore = (Get-FileHash -LiteralPath (Join-Path $b 'status.yaml') -Algorithm SHA256).Hash
$readmeBefore = (Get-FileHash -LiteralPath (Join-Path $b 'README.md') -Algorithm SHA256).Hash
$rb = New-Project $b 'mine'
Case 'C-4.4' 'a folder with a table and a README of its own: both kept to the byte, each named' ($rb.code -eq 0 -and (Get-FileHash -LiteralPath (Join-Path $b 'status.yaml') -Algorithm SHA256).Hash -eq $tableBefore -and (Get-FileHash -LiteralPath (Join-Path $b 'README.md') -Algorithm SHA256).Hash -eq $readmeBefore -and $rb.lines -contains 'kept -> status.yaml' -and $rb.lines -contains 'kept -> README.md')
$added = @($expected | Where-Object { $_ -ne 'status.yaml' -and $_ -ne 'README.md' } | Where-Object { $rb.lines -contains ('wrote -> ' + $_) -and (Test-Path -LiteralPath (Join-Path $b $_)) })
Case 'C-4.4' 'the missing pieces added' ($added.Count -eq ($expected.Count - 2))
}

# ---- cd: the preview ----
$groups['cd'] = {
$c = Join-Path $base 'c'
$rc = New-Project $c 'sample' @('-Preview')
$would = @($expected | Where-Object { $rc.lines -contains ('would write -> ' + $_) })
Case 'C-4.5' 'the preview on a folder not there: one would write line a file, the last line nothing written' ($rc.code -eq 0 -and $would.Count -eq $expected.Count -and (Get-Last $rc.lines) -eq 'nothing written' -and @($rc.lines | Where-Object { $_ -match '^wrote -> ' }).Count -eq 0)
Case 'C-4.5' 'the preview on a folder not there: the folder still not there' (-not (Test-Path -LiteralPath $c))
$d = Join-Path $base 'd'
[void] [IO.Directory]::CreateDirectory($d)
[IO.File]::WriteAllText((Join-Path $d 'AGENTS.md'), "# its own guide`n", $utf8)
$dBefore = Get-Snapshot $d
$rd = New-Project $d 'sample' @('-Preview')
Case 'C-4.5' 'the preview on a folder with a file of its own: that file kept, the others would be written, nothing written, no git folder' ($rd.code -eq 0 -and $rd.lines -contains 'kept -> AGENTS.md' -and @($rd.lines | Where-Object { $_ -match '^would write -> ' }).Count -eq ($expected.Count - 1) -and (($dBefore -join "`n") -ceq ((Get-Snapshot $d '') -join "`n")) -and -not (Test-Path -LiteralPath (Join-Path $d '.git')))
}

# ---- source: nothing outside the folder, the templates read at run time ----
$groups['source'] = {
$source = Join-Path $base 'source\method'
foreach ($dir in 'method', 'start\new-project.ps1', 'start\project') {
    [void] [IO.Directory]::CreateDirectory((Split-Path -Parent (Join-Path $source $dir)))
    Copy-Item -LiteralPath (Join-Path $repo $dir) -Destination (Join-Path $source $dir) -Recurse -Force
}
$specCopy = Join-Path $source 'method\contract_spec.md'
$specText = [IO.File]::ReadAllText($specCopy, $utf8).Replace('## 3. Depends on', '## 3. Depends on, from the copy')
[IO.File]::WriteAllText($specCopy, $specText, $utf8)
$readmeCopy = Join-Path $source 'method\README.md'
$readmeText = [regex]::Replace([IO.File]::ReadAllText($readmeCopy, $utf8), '(?m)^revision:\s*r\d+', 'revision: r99')
[IO.File]::WriteAllText($readmeCopy, $readmeText, $utf8)
$box = Join-Path $base 'box'
[void] [IO.Directory]::CreateDirectory((Join-Path $box 'beside'))
[IO.File]::WriteAllText((Join-Path $box 'beside\a file.txt'), "beside the project`n", $utf8)
$boxBefore = Get-Snapshot $box 'project'
$sourceBefore = Get-Snapshot (Join-Path $base 'source')
$rs = New-Project (Join-Path $box 'project') 'from-copy' @() (Join-Path $source 'start\new-project.ps1')
Case 'C-4.6' 'nothing written outside the folder: the folder beside it and the source the same, to the byte and the time' ($rs.code -eq 0 -and (($boxBefore -join "`n") -ceq ((Get-Snapshot $box 'project') -join "`n")) -and (($sourceBefore -join "`n") -ceq ((Get-Snapshot (Join-Path $base 'source')) -join "`n")))
$fromCopy = Read-Text (Join-Path $box 'project\CONTRACT.md')
$copyRow = Read-Text (Join-Path $box 'project\status.yaml')
Case 'C-4.3' 'the templates and the revision read at run time: the copy''s changed template and revision are the project''s' ($fromCopy.IndexOf('## 3. Depends on, from the copy') -ge 0 -and $copyRow -match 'from-copy: \{[^\n]*method: r99' -and (Same-Bytes (Join-Path $box 'project\docs\contract_spec.md') $specCopy))
}

# ---- refused: nothing written, one sentence ----
$groups['refused'] = {
$refusals = [ordered]@{
    'no name'                = @((Join-Path $base 'r1'), $null)
    'a name ending on a dot' = @((Join-Path $base 'r2'), 'sample.')
    'a name with a slash'    = @((Join-Path $base 'r3'), 'a/b')
    'a name with a space'    = @((Join-Path $base 'r4'), 'my project')
    'a device name'          = @((Join-Path $base 'r5'), 'con')
    'no folder'              = @($null, 'sample')
}
foreach ($k in $refusals.Keys) {
    $pair = $refusals[$k]
    $rr = New-Project $pair[0] $pair[1]
    $lines = @($rr.lines | Where-Object { $_.Trim() })
    $nothing = ($null -eq $pair[0]) -or -not (Test-Path -LiteralPath $pair[0])
    Case 'C-4.1' ('refused, ' + $k + ': exit 1, one sentence saying what is expected, nothing written') ($rr.code -eq 1 -and $lines.Count -eq 1 -and $lines[0] -match '^refused: .*expected.*; nothing written$' -and $nothing)
}
}

# The groups of this run: every one, or those dealt to the slice, in turn.
$groupNames = @($groups.Keys)
$groupsRun = @()
for ($gi = 0; $gi -lt $groupNames.Count; $gi++) {
    if (-not $Of -or ($gi % $Of) -eq ($Slice - 1)) { $groupsRun += $groupNames[$gi] }
}
foreach ($groupName in $groupsRun) { . $groups[$groupName] }

foreach ($k in $script:byClause.Keys) { Write-Output ('  {0}: {1} case(s)' -f $k, $script:byClause[$k]) }
if ($Of) { Write-Output ('slice {0} of {1}: {2} (of {3})' -f $Slice, $Of, ($groupsRun -join ', '), ($groupNames -join ', ')) }
if (-not $Keep) { Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue }
if ($script:failed.Count) {
    Write-Output ('new project: {0} of {1} cases failed' -f $script:failed.Count, $script:cases)
    exit 1
}
Write-Output ('new project: ALL GREEN ({0} cases)' -f $script:cases)
exit 0
