<#
.SYNOPSIS
    The token counter's cases: the rates' keys and the unpriced warning, the prices brought in from a made-up pricing
    page, this project's tokens and passes, a cache write by its kind, a message counted once, a transcript held.
    Run by the gate (method/gate/verify.ps1, through claude-code/gate/steps.ps1).

.DESCRIPTION
    Every fixture is made under target/test_tokens-<process id>/ of the repository this script sits in (throwaway git
    repositories, throwaway homes with made-up transcripts, a made-up pricing page, a copy of rates.ps1), never a real
    folder and never the network; two runs at once keep their fixtures apart, and a green run takes its folder away.
    Prints one line a failed check, then "tokens: ALL GREEN (n checks)" or "tokens: n of m checks failed".

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/tokens/test_tokens.ps1

.NOTES
    Windows PowerShell 5.1 compatible. Writes under target/test_tokens-<pid>/ only. Exit 0 all green, else 1.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
# The script sits in claude-code/tokens/: the repository is two levels up.
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$utf8 = New-Object System.Text.UTF8Encoding($false)
$base = Join-Path $root ('target/test_tokens-{0}' -f $PID)
if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force }
New-Item -ItemType Directory -Path $base | Out-Null
# The transcripts' folder follows CLAUDE_CONFIG_DIR when it is set: the checks that move the home take it away for
# their calls, and put it back.
$prevConfig = $env:CLAUDE_CONFIG_DIR
Remove-Item Env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue

$script:n = 0; $script:failed = 0
function Check([string] $name, [bool] $ok, [string] $got = '') {
    $script:n++
    if (-not $ok) { $script:failed++; Write-Host ("FAIL {0}{1}" -f $name, $(if ($got) { " (got: $got)" } else { '' })) }
}
function Put([string] $path, [string[]] $lines) {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [IO.File]::WriteAllText($path, (($lines -join "`n") + "`n"), $utf8)
}

# -- the rates: the opus-5 alias, the unpriced warning -----------------------------------------------------------
. (Join-Path $PSScriptRoot 'rates.ps1')
Check 'a transcript id reduces to its key' (((ModelKey 'claude-opus-5') -eq 'opus-5') -and ((ModelKey 'claude-opus-5-20261101') -eq 'opus-5') -and ((ModelKey 'claude-opus-5-5-20261001') -eq 'opus-5-5'))
$row = [pscustomobject]@{ Model = 'opus-5'; Input = 1000000; CacheWrite = 1000000; CacheRead = 1000000; Output = 1000000 }
$c5 = CostOf $row; $row.Model = 'opus-5-5'; $c55 = CostOf $row
Check 'opus-5 and opus-5-5 each have their own rate' (($c5 -eq 40.5) -and ($c55 -eq 32.2)) ("{0} vs {1}" -f $c5, $c55)
$row.Model = 'fable-5-2'
Check 'fable-5-2 is priced: 8 in, 16 write, 0.20 read, 40 out' ((CostOf $row) -eq 64.2) ("{0}" -f (CostOf $row))
$row.Model = 'mystery-9'
Check 'a model without a rate costs 0 and is named' (((CostOf $row) -eq 0) -and $unpriced.ContainsKey('mystery-9'))

$home2 = Join-Path $base 'home'
$tl = '{{"type":"assistant","timestamp":"2026-11-09T10:0{0}:00.000Z","message":{{"id":"msg_{1}","model":"{2}","usage":{{"input_tokens":100000,"cache_creation_input_tokens":200000,"cache_read_input_tokens":300000,"output_tokens":400000}}}}}}'
Put (Join-Path $home2 '.claude/projects/C--software-fixture/s1.jsonl') @(($tl -f 1, 'A1', 'claude-opus-5'), ($tl -f 2, 'B2', 'claude-mystery-9'))
$usageRepo = Join-Path $base 'usage'
New-Item -ItemType Directory -Path $usageRepo | Out-Null
$prevHome = $env:USERPROFILE
$env:USERPROFILE = $home2
$lines = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'usage.ps1') -Quiet -Root $usageRepo 2>$null)
$env:USERPROFILE = $prevHome
Check 'usage.ps1 prints the warning line for an id without a rate' (@($lines | Where-Object { "$_" -eq 'rates: no rate for mystery-9, counted at $0' }).Count -eq 1) ($lines -join ' | ')
Check 'and none for an id it prices' (@($lines | Where-Object { "$_" -match 'no rate for opus' }).Count -eq 0) ($lines -join ' | ')
$u = $null; $uj = Join-Path $usageRepo 'target/usage.json'
if (Test-Path -LiteralPath $uj) { $u = Get-Content -LiteralPath $uj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'usage.json names the unpriced id and prices opus-5' ($u -and ((@($u.unpriced) -join ',') -eq 'mystery-9') -and (@($u.rows | Where-Object { $_.model -eq 'opus-5' -and $_.cost_usd -gt 0 }).Count -eq 1)) $(if ($u) { (@($u.unpriced) -join ',') } else { 'no usage.json' })

# -- the rates brought in from the pricing page: a made-up page, a copy of rates.ps1, never the network --------
$upd = Join-Path $PSScriptRoot 'update_rates.ps1'
$fu = Join-Path $base 'rates'
New-Item -ItemType Directory -Path $fu | Out-Null
$hdr = '| Model                    | Base input tokens | 5m cache writes | 1h cache writes | Cache hits and refreshes | Output tokens |'
$sep = '|--------------------------|-------------------|-----------------|-----------------|--------------------------|---------------|'
$good = @(
    '| Claude Fable 5.2         | $8 / MTok         | $10 / MTok      | $16 / MTok      | $0.20 / MTok<sup>1</sup> | $40 / MTok    |',
    '| Claude Mythos 5.2 ([limited availability](https://example.invalid/a)) | $8 / MTok | $10 / MTok | $16 / MTok | $0.20 / MTok | $40 / MTok |',
    '| Claude Opus 4.8          | $4 / MTok         | $5 / MTok       | $8 / MTok       | $0.50 / MTok             | $25 / MTok    |',
    '| Claude Sonnet 5          | $2 / MTok<sup>3</sup> | $2.50 / MTok | $4 / MTok      | $0.20 / MTok             | $10 / MTok<sup>3</sup> |',
    '| Claude Haiku 5.5 (for prompts up to 100,000 tokens) | $0.10 / MTok | $0.125 / MTok | $0.20 / MTok | $0.01 / MTok | $0.50 / MTok |',
    '| Claude Haiku 5.5 (for prompts over 100,000 tokens)  | $0.50 / MTok | $0.625 / MTok | $1 / MTok    | $0.05 / MTok | $2.50 / MTok |')
function PricingPage([string] $name, [string[]] $rows, [string] $header = $hdr, [string] $heading = '## Model pricing') {
    $p = Join-Path $fu $name
    Put $p (@('# Pricing', '', $heading, '', 'Prices per million tokens.', '', $header, $sep) + $rows + @('', '<sup>1</sup> a note.', '', 'Batch:', '', '| Model | Batch input | Batch output |', '|---|---|---|', '| Claude Opus 4.8 | $99 / MTok | $99 / MTok |', '', '## Other', '', $hdr, $sep, '| Claude Opus 4.8 | $1 / MTok | $1 / MTok | $1 / MTok | $1 / MTok | $1 / MTok |'))
    return $p
}
$pg = PricingPage 'good.md' $good
# a copy of rates.ps1, its header and functions as they are, its block a fixed one so the checks hold after a real write
$rc = Join-Path $fu 'rates.ps1'
$realL = @([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'rates.ps1'), $utf8) -split '\r?\n')
$rb = [array]::IndexOf($realL, ($realL | Where-Object { $_ -match '^# -- the rates: update_rates' } | Select-Object -First 1)); $re = [array]::IndexOf($realL, '# -- the rates: end --')
$fixBlock = @("`$ratesRead = '2026-11-01'", '$rates = [ordered]@{',
    "    'fable-5-2'  = [ordered]@{ input = 8.0;  cache_write = 16.0; cache_write_5m = 10.0; cache_read = 0.20; output = 40.0 }",
    "    'fable-5-1'  = [ordered]@{ input = 10.0; cache_write = 20.0; cache_read = 0.25; output = 50.0 }",
    "    'opus-5-5'   = [ordered]@{ input = 4.0;  cache_write = 8.0;  cache_write_5m = 5.0; cache_read = 0.20; output = 20.0 }",
    "    'opus-4-8'   = [ordered]@{ input = 5.0;  cache_write = 10.0; cache_write_5m = 5.0; cache_read = 0.50; output = 25.0 }",
    "    'sonnet-5'   = [ordered]@{ input = 2.0;  cache_write = 4.0;  cache_write_5m = 2.5; cache_read = 0.20; output = 10.0 }",
    "    'haiku-5-5'  = [ordered]@{ input = 0.10; cache_write = 0.20; cache_write_5m = 0.125; cache_read = 0.01; output = 0.50 }", '}')
Check 'the rates: rates.ps1 holds its two marker lines' (($rb -gt 0) -and ($re -gt $rb))
[IO.File]::WriteAllText($rc, ((@($realL[0..$rb]) + $fixBlock + @($realL[$re..($realL.Count - 1)])) -join "`r`n"), $utf8)
$ru = Join-Path $fu 'usage.json'
[IO.File]::WriteAllText($ru, '{"unpriced":["mythos-5-2","mystery-9"]}', $utf8)
$before = [IO.File]::ReadAllBytes($rc)
function SameBytes([string] $p) { return ([Convert]::ToBase64String([IO.File]::ReadAllBytes($p)) -eq [Convert]::ToBase64String($before)) }
$ul = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $pg -RatesFile $rc -Usage $ru 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE
$uj = $ul -join ' | '
Check 'the rates: a page name keyed as a transcript id reduces, its bracket dropped' (((ModelKey 'claude-opus-4-8') -eq 'opus-4-8') -and (@($ul | Where-Object { $_ -match '^\s+new\s+mythos-5-2\s' }).Count -eq 1)) $uj
Check 'the rates: the same, a changed price old then new, a model gone from the page, each said' ((@($ul | Where-Object { $_ -match '^\s+same\s+fable-5-2$' }).Count -eq 1) -and (@($ul | Where-Object { $_ -match '^\s+changed\s+opus-4-8\s+input 5\.0 -> 4\.0, cache_write 10\.0 -> 8\.0$' }).Count -eq 1) -and (@($ul | Where-Object { $_ -match '^\s+gone\s+opus-5-5\s' }).Count -eq 1)) $uj
Check 'the rates: Haiku 5.5 at its tier up to 100,000, the other skipped, the second table ignored' ((@($ul | Where-Object { $_ -match '^\s+same\s+haiku-5-5$' }).Count -eq 1) -and (@($ul | Where-Object { $_ -match '^pricing page: 5 models read, skipped: Claude Haiku 5\.5 \(for prompts over' }).Count -eq 1)) $uj
Check 'the rates: the unpriced ids of the last usage run, each said priced or not' ((@($ul | Where-Object { $_ -match '^\s+mythos-5-2\s+the page prices it now$' }).Count -eq 1) -and (@($ul | Where-Object { $_ -match '^\s+mystery-9\s+the page does not price it$' }).Count -eq 1)) $uj
Check 'the rates: without -Write it says how many would change and writes nothing' (($code -eq 0) -and ($ul[-1] -match '^2 would change .*-Write') -and (SameBytes $rc)) ("exit $code; " + $uj)
$wl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $pg -RatesFile $rc -Usage $ru -Write 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE
$oldL = @(([Text.Encoding]::UTF8.GetString($before)) -split "`r`n"); $newT = [IO.File]::ReadAllText($rc, $utf8); $newL = @($newT -split "`r`n")
$bm = [array]::IndexOf($oldL, ($oldL | Where-Object { $_ -match '^# -- the rates: update_rates' } | Select-Object -First 1)); $em = [array]::IndexOf($oldL, '# -- the rates: end --')
$bn = [array]::IndexOf($newL, $oldL[$bm]); $en = [array]::IndexOf($newL, '# -- the rates: end --')
$outside = ($bm -gt 0) -and ($bn -eq $bm) -and ((($oldL[0..($bm - 1)]) -join "`n") -eq (($newL[0..($bn - 1)]) -join "`n")) -and ((($oldL[($em + 1)..($oldL.Count - 1)]) -join "`n") -eq (($newL[($en + 1)..($newL.Count - 1)]) -join "`n"))
$wb = [IO.File]::ReadAllBytes($rc)
Check 'the rates: -Write changes only the block and the date, in the file''s own line endings, no BOM, no temporary file left, no other repository''s copy asked for' (($code -eq 0) -and $outside -and ($newT -match "`r`n\`$ratesRead = '$((Get-Date).ToString('yyyy-MM-dd'))'`r`n") -and -not ($newT -match "[^`r]`n") -and ($wb[0] -ne 0xEF) -and (@(Get-ChildItem -LiteralPath $fu -Filter '.tmp-rates-*' -Force).Count -eq 0) -and ($wl[-1] -match '^rates\.ps1 written: ') -and (@($wl | Where-Object { $_ -match '(?i)\bcopy\b|repositor' }).Count -eq 0)) ("exit $code; " + ($wl -join ' | '))
$priced = & {
    . $rc
    $r = [pscustomobject]@{ Model = 'opus-4-8'; Input = 1000000; CacheWrite = 1000000; CacheRead = 1000000; Output = 1000000 }
    $a = CostOf $r; $r.Model = 'mythos-5-2'; $m = CostOf $r; $r.Model = 'opus-5-5'; $g = CostOf $r; $r.Model = 'haiku-5-5'; $h = CostOf $r
    "{0}|{1}|{2}|{3}" -f $a, $m, $g, $h
}
Check 'the rates: the written file prices a changed row, a new row, a row gone from the page and Haiku''s low tier' ($priced -eq '37.5|64.2|32.2|0.81') "$priced"
Check 'the rates: the gone keys kept in a group of their own under a comment' ($newT -match "# No longer on the pricing page[^`r]*`r`n    'fable-5-1'") ($newL -join ' | ')
$before = [IO.File]::ReadAllBytes($rc)
$wl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $pg -RatesFile $rc -Usage $ru -Write 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE
Check 'the rates: a second -Write changes nothing more' (($code -eq 0) -and (SameBytes $rc) -and (@($wl | Where-Object { $_ -match 'nothing to write' }).Count -eq 1) -and (@($wl | Where-Object { $_ -match '^\s+(changed|new)\s' }).Count -eq 0)) ($wl -join ' | ')
$bad = [ordered]@{
    'no heading'      = (PricingPage 'b1.md' $good $hdr '## Prices')
    'five columns'    = (PricingPage 'b2.md' $good '| Model | Base input tokens | 5m cache writes | 1h cache writes | Output tokens |')
    'not a number'    = (PricingPage 'b3.md' (@($good[0..4]) + @('| Claude Opus 4.7 | Contact sales | $5 / MTok | $8 / MTok | $0.50 / MTok | $25 / MTok |')))
    'no key'          = (PricingPage 'b4.md' (@($good) + @('| Opus latest | $5 / MTok | $5 / MTok | $8 / MTok | $0.50 / MTok | $25 / MTok |')))
    'two rows'        = (PricingPage 'b5.md' (@($good) + @($good[2])))
    'four rows'       = (PricingPage 'b6.md' @($good[0..3]))
    'no file'         = (Join-Path $fu 'missing.md')
}
foreach ($k in $bad.Keys) {
    $bl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $bad[$k] -RatesFile $rc -Usage $ru -Write 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE
    Check ("the rates: a page refused ({0}), one line, exit 1, the file byte for byte" -f $k) (($code -eq 1) -and ($bl.Count -eq 1) -and ($bl[0] -match '^update_rates: refused, .*; rates\.ps1 unchanged$') -and (SameBytes $rc)) ("exit $code; " + ($bl -join ' | '))
}
$dg = PricingPage 'digits.md' (@($good) + @('| Claude Haiku 9 | $0.0125 / MTok | $0.015625 / MTok | $0.025 / MTok | $0.00125 / MTok | $0.0625 / MTok |'))
$dl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $dg -RatesFile $rc -Usage $ru 2>&1 | ForEach-Object { "$_" })
Check 'the rates: a price keeps every digit the page gives' (@($dl | Where-Object { $_ -match '^\s+new\s+haiku-9\s+input 0\.0125, write 0\.025, 5m write 0\.015625, read 0\.00125, output 0\.0625$' }).Count -eq 1) ($dl -join ' | ')
$nm = Join-Path $fu 'nomarks.ps1'
Put $nm @('$rates = [ordered]@{', '}')
$before = [IO.File]::ReadAllBytes($nm)
$bl = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $upd -From $pg -RatesFile $nm -Usage $ru -Write 2>&1 | ForEach-Object { "$_" }); $code = $LASTEXITCODE
Check 'the rates: a rates file without its two marker lines refused, left as it was' (($code -eq 1) -and ($bl[0] -match 'marker lines') -and (SameBytes $nm)) ("exit $code; " + ($bl -join ' | '))

# -- the tokens of this project, and of the machine: two projects, a worktree of one, a project with none ----------
# A transcript folder is named after the path the session was opened in, every character but a letter or a digit "-".
function Folder([string] $p) { return [regex]::Replace($p, '[^A-Za-z0-9]', '-') }
$home3 = Join-Path $base 'home3'
$tokA = Join-Path $base 'tokA'; $tokC = Join-Path $base 'tokC'
foreach ($r in @($tokA, $tokC)) { New-Item -ItemType Directory -Path $r -Force | Out-Null; $null = & git.exe -C $r init -q 2>$null }
$note = '{{"type":"user","timestamp":"2026-11-09T11:0{0}:00.000Z","message":{{"role":"user","content":"<task-notification><task-id>t{0}</task-id><summary>Agent \"pass {0}\" finished</summary><usage><subagent_tokens>1000</subagent_tokens><tool_uses>3</tool_uses><duration_ms>120000</duration_ms></usage></task-notification>"}}}}'
Put (Join-Path $home3 ('.claude/projects/{0}/s1.jsonl' -f (Folder $tokA))) @(($tl -f 1, 'A1', 'claude-opus-5'), ($note -f 1))
Put (Join-Path $home3 ('.claude/projects/{0}--claude-worktrees-w1/s2.jsonl' -f (Folder $tokA))) @(($tl -f 2, 'W2', 'claude-opus-5'))
# a pass the thread launched: its own transcript under the session's subagents folder
Put (Join-Path $home3 ('.claude/projects/{0}/s1/subagents/agent-a1.jsonl' -f (Folder $tokA))) @(($tl -f 4, 'P4', 'claude-opus-5'))
Put (Join-Path $home3 '.claude/projects/C--elsewhere-beta/s3.jsonl') @(($tl -f 3, 'B3', 'claude-opus-5'), ($note -f 2))
$env:USERPROFILE = $home3
foreach ($r in @($tokA, $tokC)) {
    foreach ($s in @('usage.ps1', 'passes.ps1')) { $null = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot $s) -Quiet -Root $r -Out (Join-Path $r 'out') 2>$null }
}
$env:USERPROFILE = $prevHome
$ua = $null; $uj = Join-Path $tokA 'out/usage.json'; if (Test-Path -LiteralPath $uj) { $ua = Get-Content -LiteralPath $uj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'this project''s tokens: its folder and its worktree''s, the machine''s apart' ($ua -and $ua.totals_here.messages -eq 3 -and $ua.totals.messages -eq 4) $(if ($ua) { 'here {0} of {1}' -f $ua.totals_here.messages, $ua.totals.messages } else { 'no usage.json under -Out' })
$pr = @(); if ($ua) { $pr = @($ua.rows | Where-Object { $_.here } | ForEach-Object { '{0}:{1}' -f $_.pass, $_.messages }) }
Check 'the thread and its passes apart: a sub-agent''s own transcript is a pass, the thread''s files are not' (($pr -contains 'True:1') -and ($pr -contains 'False:2') -and $pr.Count -eq 2) ($pr -join ', ')
$pa = $null; $pj = Join-Path $tokA 'out/passes.json'; if (Test-Path -LiteralPath $pj) { $pa = Get-Content -LiteralPath $pj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'this project''s passes: the one its thread launched, the other project''s apart' ($pa -and @($pa.rows).Count -eq 2 -and (@($pa.rows | Where-Object { $_.here }) | ForEach-Object { $_.pass }) -eq 'pass 1') $(if ($pa) { @($pa.rows | ForEach-Object { '{0} here={1}' -f $_.pass, $_.here }) -join ', ' } else { 'no passes.json' })
Check '-Out writes nothing in the repository read' (-not (Test-Path -LiteralPath (Join-Path $tokA 'target'))) 'a target/ in the repository'
$uc = $null; $uj = Join-Path $tokC 'out/usage.json'; if (Test-Path -LiteralPath $uj) { $uc = Get-Content -LiteralPath $uj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'a project with no transcript: none of its own, the machine''s still there' ($uc -and $uc.totals_here.messages -eq 0 -and $uc.totals.messages -eq 4) $(if ($uc) { 'here {0} of {1}' -f $uc.totals_here.messages, $uc.totals.messages } else { 'no usage.json' })
# usage.ps1 writes each message's minute beside its rows, this project's only: the made-up transcripts of tokA
Check 'usage.json: this project''s messages by their minute, thread and pass apart, the rows unchanged' ($ua -and @($ua.minutes).Count -eq 3 -and ((@($ua.minutes | ForEach-Object { '{0}/{1}/{2}' -f $_[0], $_[1], $_[2] }) -join ',') -match '^\d{4}-\d{2}-\d{2} \d{2}:01/False/1,\d{4}-\d{2}-\d{2} \d{2}:02/False/1,\d{4}-\d{2}-\d{2} \d{2}:04/True/1$')) $(if ($ua) { @($ua.minutes | ForEach-Object { '{0}/{1}/{2}' -f $_[0], $_[1], $_[2] }) -join ',' } else { 'no usage.json' })

# -- a cache write priced by its kind, a pass priced by its exact model, a message in two transcripts counted once, a
# transcript held by another process skipped and counted, the transcripts' folder named by CLAUDE_CONFIG_DIR ---------
$cost = & {
    . (Join-Path $PSScriptRoot 'rates.ps1')
    $rates['t-1'] = [ordered]@{ input = 0.0; cache_write = 10.0; cache_write_5m = 4.0; cache_read = 0.0; output = 0.0 }
    $rates['t-2'] = [ordered]@{ input = 0.0; cache_write = 10.0; cache_read = 0.0; output = 0.0 }
    $split = [pscustomobject]@{ Model = 't-1'; Input = 0; CacheWrite = 1000000; CacheWrite5m = 400000; CacheRead = 0; Output = 0 }
    $whole = [pscustomobject]@{ Model = 't-1'; Input = 0; CacheWrite = 1000000; CacheRead = 0; Output = 0 }
    $old = [pscustomobject]@{ Model = 't-2'; Input = 0; CacheWrite = 1000000; CacheWrite5m = 400000; CacheRead = 0; Output = 0 }
    $u = UsageOf '{"usage":{"input_tokens":1,"cache_creation_input_tokens":1000,"cache_read_input_tokens":2,"output_tokens":3,"cache_creation":{"ephemeral_1h_input_tokens":600,"ephemeral_5m_input_tokens":400}}}'
    '{0}|{1}|{2}|{3}' -f (CostOf $split), (CostOf $whole), (CostOf $old), $u.CacheWrite5m
}
Check 'a cache write priced by its kind: the five minutes and the hour apart, a message without the split at the hour''s rate, a rate without the five minutes at the hour''s' ($cost -eq '7.6|10|10|400') "$cost"
$tokD = Join-Path $base 'tokD'
New-Item -ItemType Directory -Path $tokD -Force | Out-Null; $null = & git.exe -C $tokD init -q 2>$null
$home4 = Join-Path $base 'home4'
$pd = Join-Path $home4 ('.claude/projects/{0}' -f (Folder $tokD))
$ml = '{{"type":"assistant","sessionId":"{0}","timestamp":"2026-11-18T10:{1}:00.000Z","message":{{"id":"msg_{2}","model":"{3}","usage":{{"input_tokens":100000,"cache_creation_input_tokens":1000000,"cache_read_input_tokens":300000,"output_tokens":400000,"cache_creation":{{"ephemeral_5m_input_tokens":{4},"ephemeral_1h_input_tokens":{5}}}}}}}}}'
$launch = '{"type":"assistant","timestamp":"2026-11-18T09:00:00.000Z","message":{"content":[{"type":"tool_use","name":"Agent","input":{"description":"pass 9","prompt":"x","model":"opus"}}]}}'
$done = '{"type":"user","timestamp":"2026-11-18T11:00:00.000Z","message":{"role":"user","content":"<task-notification><task-id>t9</task-id><summary>Agent \"pass 9\" finished</summary><usage><subagent_tokens>2000</subagent_tokens><tool_uses>3</tool_uses><duration_ms>60000</duration_ms></usage></task-notification>"}}'
Put (Join-Path $pd 's5.jsonl') @($launch, ($ml -f 's5', '01', 'H1', 'claude-opus-4-8', 400000, 600000), ($ml -f 'zz', '02', 'U1', 'claude-opus-4-8', 0, 1000000), $done)
Put (Join-Path $pd 's5/subagents/agent-t9.jsonl') @(($ml -f 's5', '03', 'P1', 'claude-opus-4-8', 1000000, 0), ($ml -f 's5', '04', 'P2', 'claude-mystery-9', 1000000, 0))
Put (Join-Path $home4 '.claude/projects/C--elsewhere-copy/s6.jsonl') @(($ml -f 's5', '01', 'H1', 'claude-opus-4-8', 400000, 600000), ($ml -f 'zz', '02', 'U1', 'claude-opus-4-8', 0, 1000000))
Put (Join-Path $pd 'held.jsonl') @(($ml -f 'held', '05', 'L1', 'claude-opus-4-8', 0, 0))
$env:CLAUDE_CONFIG_DIR = Join-Path $home4 '.claude'
$hold = [IO.File]::Open((Join-Path $pd 'held.jsonl'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None)
try {
    $ul4 = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'usage.ps1') -Quiet -Root $tokD -Out (Join-Path $tokD 'out') 2>$null | ForEach-Object { "$_" }); $uc4 = $LASTEXITCODE
    $pl4 = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'passes.ps1') -Quiet -Root $tokD -Out (Join-Path $tokD 'out') 2>$null | ForEach-Object { "$_" }); $pc4 = $LASTEXITCODE
} finally { $hold.Close() }
Remove-Item Env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue
$u4 = $null; $uj = Join-Path $tokD 'out/usage.json'; if (Test-Path -LiteralPath $uj) { $u4 = Get-Content -LiteralPath $uj -Raw -Encoding UTF8 | ConvertFrom-Json }
$p4 = $null; $pj = Join-Path $tokD 'out/passes.json'; if (Test-Path -LiteralPath $pj) { $p4 = Get-Content -LiteralPath $pj -Raw -Encoding UTF8 | ConvertFrom-Json }
Check 'the transcripts'' folder named by CLAUDE_CONFIG_DIR' ($u4 -and $u4.transcripts -and $u4.totals.messages -ge 1) ($ul4 -join ' | ')
Check 'a message in two transcripts counted once, for the transcript it was written in; one neither says, the first read kept and said' ($u4 -and ($u4.totals.messages -eq 4) -and ($u4.totals_here.messages -eq 3) -and ($u4.untold -eq 1) -and (@($ul4 | Where-Object { $_ -match '^usage: 1 message\(s\) found in two transcripts' }).Count -eq 1)) $(if ($u4) { 'all {0} here {1} untold {2}; {3}' -f $u4.totals.messages, $u4.totals_here.messages, $u4.untold, ($ul4 -join ' | ') } else { 'no usage.json' })
Check 'a transcript held by another process is skipped and counted in one line, the log still written' (($uc4 -eq 0) -and $u4 -and ($u4.skipped -eq 1) -and (@($ul4 | Where-Object { $_ -match '^usage: 1 transcript\(s\) skipped, held by another process: held\.jsonl$' }).Count -eq 1) -and ($pc4 -eq 0) -and (@($pl4 | Where-Object { $_ -match '^passes: 1 transcript\(s\) skipped' }).Count -eq 1)) (($ul4 + $pl4) -join ' | ')
$r48 = $null; & { . (Join-Path $PSScriptRoot 'rates.ps1'); $script:r48 = $rates['opus-4-8'] }
$w5r = $r48.cache_write; if ($r48.Contains('cache_write_5m')) { $w5r = $r48.cache_write_5m }
$wantH1 = [math]::Round((100000 * $r48.input + 400000 * $w5r + 600000 * $r48.cache_write + 300000 * $r48.cache_read + 400000 * $r48.output) / 1e6, 2)
$h1 = $null; if ($u4) { $h1 = @($u4.rows | Where-Object { $_.here -and -not $_.pass })[0] }
Check 'usage.json: a message''s five-minute write beside its total, priced by its kind' ($h1 -and ($h1.cache_write -eq 1000000) -and ($h1.cache_write_5m -eq 400000) -and ([math]::Abs($h1.cost_usd - $wantH1) -lt 0.006)) $(if ($h1) { '{0} {1} {2} want {3}' -f $h1.cache_write, $h1.cache_write_5m, $h1.cost_usd, $wantH1 } else { 'no row' })
$wantP = [math]::Round((100000 * $r48.input + 1000000 * $w5r + 300000 * $r48.cache_read + 400000 * $r48.output) / 1e6, 2)
$p9 = $null; if ($p4) { $p9 = @($p4.rows | Where-Object { $_.pass -eq 'pass 9' })[0] }
Check 'a pass priced by each message''s exact model: an unknown one at $0, named in passes.json and in the same warning line' ($p9 -and ($p9.model -eq 'opus') -and ([math]::Abs($p9.usd - $wantP) -lt 0.006) -and ($p9.cache_write_5m -eq 2000000) -and ((@($p4.unpriced) -join ',') -eq 'mystery-9') -and (@($pl4 | Where-Object { $_ -eq 'rates: no rate for mystery-9, counted at $0' }).Count -eq 1)) $(if ($p9) { '{0} {1} want {2}; {3}' -f $p9.model, $p9.usd, $wantP, ($pl4 -join ' | ') } else { 'no pass 9; ' + ($pl4 -join ' | ') })

if ($null -ne $prevConfig) { $env:CLAUDE_CONFIG_DIR = $prevConfig }
if ($script:failed) { Write-Host ("tokens: {0} of {1} checks failed (the fixtures kept: {2})" -f $script:failed, $script:n, $base); exit 1 }
Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ("tokens: ALL GREEN ({0} checks)" -f $script:n)
exit 0
