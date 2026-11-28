<#
.SYNOPSIS
    rates.ps1 - the API's list prices and the one way to price a message, dot-sourced by usage.ps1 and passes.ps1
    so the table lives once (the two logs price the same four kinds at the same rates). Not run alone.

.DESCRIPTION
    The API's list prices, USD per million tokens, what a message would cost at the price per token of the API,
    brought in from platform.claude.com/docs/en/about-claude/pricing.md by update_rates.ps1: never typed by hand.
    The kinds: fresh input, a cache write for one hour (`cache_write`) and for five minutes (`cache_write_5m`: a
    sub-agent's transcripts write for five minutes), a cache read, output. A model missing here costs 0, is named
    in the JSON (`unpriced`) and printed by usage.ps1 and passes.ps1 as a line
    `rates: no rate for <id>, counted at $0`, the page's warning row.
#>
# -- the rates: update_rates.ps1 writes from here to the end line; a change by hand here is lost at its next write --
$ratesRead = '2026-11-20'
# Read on that day off the pricing page, its table "Model pricing": base input, 1h cache writes, 5m cache
# writes, cache hits and refreshes, output.
# Skipped: Claude Haiku 5.5 (for prompts over 100,000 tokens); the model is priced at its tier up to it.
$rates = [ordered]@{
    'fable-5-2'  = [ordered]@{ input = 8.0;   cache_write = 16.0;  cache_write_5m = 10.0;   cache_read = 0.2;   output = 40.0 }
    'mythos-5-2' = [ordered]@{ input = 8.0;   cache_write = 16.0;  cache_write_5m = 10.0;   cache_read = 0.2;   output = 40.0 }
    'fable-5-1'  = [ordered]@{ input = 10.0;  cache_write = 20.0;  cache_write_5m = 12.5;   cache_read = 0.25;  output = 50.0 }
    'mythos-5-1' = [ordered]@{ input = 10.0;  cache_write = 20.0;  cache_write_5m = 12.5;   cache_read = 0.25;  output = 50.0 }
    'fable-5'    = [ordered]@{ input = 10.0;  cache_write = 20.0;  cache_write_5m = 12.5;   cache_read = 1.0;   output = 50.0 }
    'mythos-5'   = [ordered]@{ input = 10.0;  cache_write = 20.0;  cache_write_5m = 12.5;   cache_read = 1.0;   output = 50.0 }
    'opus-5-5'   = [ordered]@{ input = 4.0;   cache_write = 8.0;   cache_write_5m = 5.0;    cache_read = 0.2;   output = 20.0 }
    'opus-5'     = [ordered]@{ input = 5.0;   cache_write = 10.0;  cache_write_5m = 6.25;   cache_read = 0.5;   output = 25.0 }
    'opus-4-8'   = [ordered]@{ input = 5.0;   cache_write = 10.0;  cache_write_5m = 6.25;   cache_read = 0.5;   output = 25.0 }
    'opus-4-7'   = [ordered]@{ input = 5.0;   cache_write = 10.0;  cache_write_5m = 6.25;   cache_read = 0.5;   output = 25.0 }
    'opus-4-6'   = [ordered]@{ input = 5.0;   cache_write = 10.0;  cache_write_5m = 6.25;   cache_read = 0.5;   output = 25.0 }
    'opus-4-5'   = [ordered]@{ input = 5.0;   cache_write = 10.0;  cache_write_5m = 6.25;   cache_read = 0.5;   output = 25.0 }
    'opus-4-1'   = [ordered]@{ input = 15.0;  cache_write = 30.0;  cache_write_5m = 18.75;  cache_read = 1.5;   output = 75.0 }
    'opus-4'     = [ordered]@{ input = 15.0;  cache_write = 30.0;  cache_write_5m = 18.75;  cache_read = 1.5;   output = 75.0 }
    'sonnet-5-5' = [ordered]@{ input = 2.0;   cache_write = 4.0;   cache_write_5m = 2.5;    cache_read = 0.1;   output = 10.0 }
    'sonnet-5'   = [ordered]@{ input = 2.0;   cache_write = 4.0;   cache_write_5m = 2.5;    cache_read = 0.2;   output = 10.0 }
    'sonnet-4-6' = [ordered]@{ input = 3.0;   cache_write = 6.0;   cache_write_5m = 3.75;   cache_read = 0.3;   output = 15.0 }
    'sonnet-4-5' = [ordered]@{ input = 3.0;   cache_write = 6.0;   cache_write_5m = 3.75;   cache_read = 0.3;   output = 15.0 }
    'sonnet-4'   = [ordered]@{ input = 3.0;   cache_write = 6.0;   cache_write_5m = 3.75;   cache_read = 0.3;   output = 15.0 }
    'haiku-5-5'  = [ordered]@{ input = 0.1;   cache_write = 0.2;   cache_write_5m = 0.125;  cache_read = 0.01;  output = 0.5 }
    'haiku-4-5'  = [ordered]@{ input = 1.0;   cache_write = 2.0;   cache_write_5m = 1.25;   cache_read = 0.1;   output = 5.0 }
}
# -- the rates: end --
$unpriced = @{}

# A transcript's "model":"claude-opus-5-5-20261001" as the table's key "opus-5-5"; none read is "?".
function ModelKey([string] $m) {
    if (-not $m) { return '?' }
    return ($m -replace '^claude-', '' -replace '-\d{8}$', '')
}

# The dollars of one row with .Model, .Input, .CacheWrite, .CacheRead, .Output, and .CacheWrite5m when it has one;
# a model without a rate costs 0 and is named in $unpriced of the script that dot-sourced this file.
# A cache write is priced by its kind: `CacheWrite` is every token written, `CacheWrite5m` the part of it written for
# five minutes, at the model's `cache_write_5m`; the rest, and every write of a message that does not say its kind,
# at the one-hour `cache_write`. A rate without `cache_write_5m` (a rates file older than the split) prices the five
# minutes at the hour's rate, as before: never a rate guessed.
function CostOf($r) {
    if (-not $rates.Contains($r.Model)) { $script:unpriced[$r.Model] = $true; return 0.0 }
    $p = $rates[$r.Model]
    $w5 = [int64] 0
    if ($r.PSObject.Properties['CacheWrite5m'] -and $r.CacheWrite5m) { $w5 = [int64] [Math]::Min([int64] $r.CacheWrite5m, [int64] $r.CacheWrite) }
    $rate5 = $p.cache_write
    if ($p.Contains('cache_write_5m')) { $rate5 = $p.cache_write_5m }
    return ($r.Input * $p.input + $w5 * $rate5 + ($r.CacheWrite - $w5) * $p.cache_write + $r.CacheRead * $p.cache_read + $r.Output * $p.output) / 1e6
}

# One transcript line's usage: {Input, CacheWrite, CacheWrite5m, CacheRead, Output}, or $null when the line holds
# none. CacheWrite is the total the line gives; CacheWrite5m its five-minute part when the line splits it
# (`"cache_creation":{"ephemeral_5m_input_tokens":...,"ephemeral_1h_input_tokens":...}`), else 0.
function UsageOf([string] $line) {
    if (-not $line.Contains('"usage":{')) { return $null }
    $u = [regex]::Match($line, '"usage":\{"input_tokens":(\d+),"cache_creation_input_tokens":(\d+),"cache_read_input_tokens":(\d+),"output_tokens":(\d+)')
    if (-not $u.Success) { return $null }
    $w5 = [int64] 0
    $cc = [regex]::Match($line, '"cache_creation":\{([^}]*)\}')
    if ($cc.Success) { $m5 = [regex]::Match($cc.Groups[1].Value, '"ephemeral_5m_input_tokens":(\d+)'); if ($m5.Success) { $w5 = [int64] $m5.Groups[1].Value } }
    return [pscustomobject]@{ Input = [int64] $u.Groups[1].Value; CacheWrite = [int64] $u.Groups[2].Value; CacheWrite5m = $w5; CacheRead = [int64] $u.Groups[3].Value; Output = [int64] $u.Groups[4].Value }
}

# Claude Code's transcripts on this machine: `$env:CLAUDE_CONFIG_DIR/projects` when the variable is set, else
# `<the user's folder>/.claude/projects`.
function TranscriptsDir {
    if ($env:CLAUDE_CONFIG_DIR) { return (Join-Path $env:CLAUDE_CONFIG_DIR 'projects') }
    $h = $env:USERPROFILE; if (-not $h) { $h = $env:HOME }
    return (Join-Path $h '.claude\projects')
}

# A transcript opened for reading while Claude Code may still be writing it (its writes shared): a StreamReader, or
# $null when the file cannot be opened at all (held whole by another process), so the caller skips it and counts it.
function OpenTranscript([string] $path) {
    $share = [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
    try { $fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, $share) } catch { return $null }
    return (New-Object System.IO.StreamReader -ArgumentList $fs, ([Text.Encoding]::UTF8))
}

# The project of a transcript: the top folder under the transcripts' folder, as Claude Code names it after the path
# a session was opened in, a worktree's tail (`--claude-worktrees-<name>`) folded into its repository; nothing else
# dropped (the placeholders of the page scrub a user's folder name).
function ProjectOfTop([string] $top) { return ($top -replace '--claude-worktrees-.*$', '') }
