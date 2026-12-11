<#
.SYNOPSIS
    Hook on shell calls: one command per call, git judged by what it does, the key files and the
    layer's own files refused through the shell, a recursive delete of a root refused.

.DESCRIPTION
    PreToolUse on Bash and PowerShell: reads the call as JSON on stdin and answers, in order:
      1. a second command or a command inside the line, read as the call's shell reads it (quoted
         text blanked; inside double quotes, where both shells still run `$( )`, read too): a chain
         (`;`, `&&`, `||`, a single `&`, a pipe into a script block or an interpreter, a loop, a
         heredoc, a second line), `$( )`, a backtick (Bash), `<( )` `>( )`, a subshell or a
         parenthesised command, a script block (PowerShell), a call operator on a computed target,
         eval, Invoke-Expression, Start-Process and their aliases wherever a command starts and however
         the name is written, an encoded command, a line ending at a newline or a carriage return
         alone: deny, "one command per call";
      2. a key or token file named anywhere in the line (anthropic_key, mail_token, config/token,
         a path ending in _token, a .pem, ~/.ssh, an id_rsa), in pieces, by a wildcard that can
         reach one, or a whole folder holding one read: deny;
      3. a redirect into a file (`>`, `>>`; `2>&1`, `> $null`, `> /dev/null` pass): deny, files go
         through Write and Edit, where the edit guard sees them;
      4. a writing command (Set-Content, Copy-Item, cp, mv, tee, sed, New-Item ...), read past a
         wrapper (env, xargs, cmd /c), naming a path under a status.yaml row whose `edits` is `ask`
         or `locked` (every table above the path read, the strictest row winning), under ~/.claude,
         in the grant markers' folder, inside a .git folder, a key file, the owner's own rules
         (local/settings.own.json of any clone), a script the lists let run
         without asking (data_folders.ps1's Get-ListedScripts; the lists unreadable, every script
         file), or naming a path in an unusual form (an 8.3 short name, a stream suffix, a device or
         network path): deny; so is a target behind a variable the hook does not resolve, and a link
         made toward such a path; a copy is judged by where it writes only;
      4b. a reading program carrying the option or the file that makes it write (sort -o / --output,
         uniq <in> <out>), in any segment: deny toward such a path, ask elsewhere, whatever the lists
         allow for its reading form; PowerShell's `sort`, Sort-Object, writes nothing and is left;
      5. a recursive delete (rm -r, Remove-Item -Recurse, in any order, by any name or alias) of a
         root (a drive, the home folder, the users' folder, the folder of the repositories,
         Windows), or a root fed to it through the pipe: deny; the command cmd /c, bash -c or
         powershell -Command is handed is judged as the call's own;
      5b. a call that runs grant.ps1, by any path, in either shell: ask, always (C-6.16);
      6. git, wherever -C and the options sit: allow for the read verbs and the local changes
         (add, commit, fetch, pull --ff-only, merge, worktree, branch, switch, checkout of a
         branch), allow for a plain push of a repository the lists name as the agent's own
         (`env.METHOD_PUSH_REPOS` of local/settings.own.json when the owner's own file names it, else of
         claude-code/lists/settings.user.json); ask for everything else: any
         other push, any force in any spelling, an explicit address, clone, config, -c, rebase,
         reset, clean, filter-*, branch -D, remote add|set-url. A git call piped into anything but
         a read-only filter asks. An allow stands only when the whole line is that one git call:
         the git decision checks the line again itself (Get-GitDecision), and only when every
         option after the verb is on the hook's list for that verb, written whole ($GitOptionSpecs:
         git takes a shortened option name, so `--forc` or `--amen` ask). A git call that is no
         read, run in a data folder of the lists or naming one (data_folders.ps1's Get-DataCall,
         junctions followed), asks, so the asks hook sees it and never grants it; in an open folder
         of a data folder (`env.METHOD_DATA_OPEN`), `add` and `commit` carrying a path inside it
         are let through as anywhere else (C-5.15, C-4.12);
      7. then, for a call not refused nor asked above: a call naming a data folder by a path (the
         folder, a file or a folder under it, a folder that holds it, a wildcard that can reach it,
         a path written elsewhere whose real place is one of those), or run in one, or a listing or
         a search with no path run in a folder that holds one: ask, whatever the command, a git read
         among them (C-7.2, Get-DataShellReach). A path under an open folder of a data folder, and
         a call run there, are judged by the clauses above (C-7.3), git there as `add` or `commit`
         with a path inside it only (C-5.15).
    A builder's call (C-6.19; Test-BuilderCall of data_folders.ps1: its agent `builder`, or the
    permission mode `dontAsk`): wherever the hook would ask (git that prompts, the grant, a write it
    asks for, a data folder), it refuses instead, its reason followed by the builder's sentence; a
    call naming an open folder of a data folder, or run in one, is refused too (C-7.5).
    Anything else: silent, the rule lists decide. Another tool: silent. Input that is not JSON,
    empty input, a shell call with no command, or any error of the hook: refused with one line on
    the error stream and exit 2 (a block whatever the rule lists say).
    The hook names no folder of a machine: its repository is found from its own folder by
    repo_root.ps1 beside it (Get-HookRepo: above claude-code/hooks, the plugin's, through
    any junction, else METHOD_REPO), and `<METHOD>` in the lists' METHOD_PUSH_REPOS is that
    folder. No repository found, or no repo_root.ps1: every shell call refused, exit 2.

.EXAMPLE
    one_command.ps1 -Command 'git status; git log'                  # the test entry: the decision, or nothing
    one_command.ps1 -Command 'git -C C:/x push' -Cwd C:/x -Tool PowerShell
    . one_command.ps1 -Lib                                          # the functions only (the lint's way in)
#>
param([string]$Command, [string]$Cwd, [string]$Tool = 'Bash', [switch]$Lib)
$ErrorActionPreference = 'Stop'
$OneCommandRoot = $PSScriptRoot
$GrantsRoot = Join-Path $env:LOCALAPPDATA 'method-grants'
# The repository this hook belongs to, from its own folder: its lists name the agent's own repositories,
# the folder above it holds the repositories. None found (or no repo_root.ps1 beside the hook): refused.
$HookRepo = $null
try { . (Join-Path $PSScriptRoot 'repo_root.ps1'); $HookRepo = Get-HookRepo $PSScriptRoot } catch { $HookRepo = $null }
# The reader of the lists' scripts run without asking (C-6.12, C-4.8); missing: every script file protected.
try { . (Join-Path $PSScriptRoot 'data_folders.ps1') } catch { }

# -- 1. The chain, and a command inside the line ----------------------------------------------
# One pass over the line, read left to right as the call's shell reads it. It gives the line with
# its quoted text blanked (`''`, `""`; the rest kept as written) and the first sign of a second
# command or of a command run inside the line, outside quotes or inside the quotes that still run one.
#   Bash: '...' literal, $'...' with its backslash escapes, "..." where $( ) and a backtick still run,
#     a backslash the escape; refused: ;, && and ||, a single & (the redirects >& <& &> 2>&1 pass),
#     |&, $( ), a backtick, <( ) >( ), a subshell ( ), a quote left open, a line break that is not a
#     continuation.
#   PowerShell: '...' ('' inside) and @'...'@ literal, "..." and @"..."@ where $( ) still runs, the
#     backtick the escape (a backslash is a plain character); refused: ; & (but 2>&1 and a call
#     operator first or after | or = on a target written out), $( ) @( ) ( ), a script block or
#     hashtable { }, ${ } naming a path, a typographic quote (PowerShell reads it as a quote), a quote
#     left open, a line break that is not a continuation.
$TypoQuotes = [char[]]@(0x2018, 0x2019, 0x201A, 0x201B, 0x201C, 0x201D, 0x201E)
function Read-Line([string]$s, [string]$tool = 'Bash') {
    $ps = $tool -eq 'PowerShell'
    $b = New-Object System.Text.StringBuilder
    $st = @{ found = '' }
    $set = { param($why) if (-not $st.found) { $st.found = $why } }
    if ($ps -and $s.IndexOfAny($TypoQuotes) -ge 0) { & $set 'a typographic quote (PowerShell reads it as a quote: write straight quotes)' }
    $n = $s.Length; $i = 0
    $prevCh = ''   # the character just before, when it was outside quotes and not escaped
    $prevNs = ''   # the last character outside quotes that is not a space ('q' after a quoted text, 'e' after an escape)
    while ($i -lt $n) {
        $c = [string]$s[$i]
        $next = if ($i + 1 -lt $n) { [string]$s[$i + 1] } else { '' }
        # PowerShell's here-strings: @' or @" at the end of a line, closed by '@ or "@ at the start of one.
        if ($ps -and $c -eq '@' -and ($next -eq "'" -or $next -eq '"')) {
            $m = [regex]::Match($s.Substring($i), '^@([''"])[ \t]*(?:\r\n?|\n)([\s\S]*?)(?:\r\n?|\n)\1@')
            if ($m.Success) {
                if ($m.Groups[1].Value -eq '"') {
                    if ([regex]::IsMatch($m.Groups[2].Value, '(?<!`)(``)*\$\(')) { & $set 'a `$( )` inside a here-string in double quotes (PowerShell runs it there)' }
                    [void]$b.Append('""')
                } else { [void]$b.Append("''") }
                $i += $m.Length; $prevCh = ''; $prevNs = 'q'; continue
            }
        }
        if ($c -eq "'") {
            $ansi = (-not $ps) -and $prevCh -eq '$'
            $j = $i + 1; $closed = $false
            while ($j -lt $n) {
                $d = [string]$s[$j]
                if ($ansi -and $d -eq '\') { $j += 2; continue }
                if ($d -eq "'") {
                    if ($ps -and $j + 1 -lt $n -and $s[$j + 1] -eq "'") { $j += 2; continue }
                    $closed = $true; break
                }
                $j++
            }
            if (-not $closed) { & $set 'a quote left open' }
            [void]$b.Append("''"); $i = [Math]::Min($j + 1, $n); $prevCh = ''; $prevNs = 'q'; continue
        }
        if ($c -eq '"') {
            $j = $i + 1; $closed = $false
            while ($j -lt $n) {
                $d = [string]$s[$j]
                if (($ps -and $d -eq '`') -or (-not $ps -and $d -eq '\')) { $j += 2; continue }
                if ($d -eq '"') {
                    if ($ps -and $j + 1 -lt $n -and $s[$j + 1] -eq '"') { $j += 2; continue }
                    $closed = $true; break
                }
                if ($d -eq '$' -and $j + 1 -lt $n -and $s[$j + 1] -eq '(') { & $set 'a `$( )` inside double quotes (the shell runs it there)' }
                if (-not $ps -and $d -eq '`') { & $set 'a backtick inside double quotes (bash runs the command it holds)' }
                $j++
            }
            if (-not $closed) { & $set 'a quote left open' }
            [void]$b.Append('""'); $i = [Math]::Min($j + 1, $n); $prevCh = ''; $prevNs = 'q'; continue
        }
        # The escape: kept as written (the chain checks of Find-Chain read it so), the next character taken whole.
        if ((-not $ps -and $c -eq '\') -or ($ps -and $c -eq '`')) {
            $k = $i + 1
            if ($k -lt $n -and $s[$k] -eq "`r" -and $k + 1 -lt $n -and $s[$k + 1] -eq "`n") { $k++ }
            $k = [Math]::Min($k + 1, $n)
            [void]$b.Append($s.Substring($i, $k - $i)); $i = $k; $prevCh = ''; $prevNs = 'e'; continue
        }
        # A line ends at a newline, at a carriage return alone, or at the two together (C-6.5); kept as one newline.
        if ($c -eq "`n" -or $c -eq "`r") {
            $k = $i + 1
            if ($c -eq "`r" -and $next -eq "`n") { $k++ }
            $before = $b.ToString().TrimEnd()
            $after = $s.Substring($k).Trim()
            if ($before -and $after -and -not $before.EndsWith('|')) { & $set 'a second line' }
            [void]$b.Append("`n"); $i = $k; $prevCh = ''; continue
        }
        if ($c -eq ';') { & $set 'a `;` chain' }
        elseif ($c -eq '&') {
            if ($next -eq '&') { & $set 'an `&&` chain' }
            elseif ($prevCh -eq '>' -or $prevCh -eq '<') { }
            elseif (-not $ps -and $next -eq '>') { }
            elseif (-not $ps -and $prevCh -eq '|') { & $set 'a `|&` pipe (write `2>&1 |`)' }
            elseif ($ps -and ($prevNs -eq '' -or $prevNs -eq '|' -or $prevNs -eq '=')) {
                # The call operator, on a target written out: a bare word, a path, a quoted name holding no variable.
                $rest = $s.Substring($i + 1).TrimStart()
                $literal = ($rest -match '^[A-Za-z0-9._\\/:~-]') -or ($rest -match "^'") -or ($rest -match '^"[^"$`]*"')
                if (-not $literal) { & $set 'a call operator `&` on a target that is not written out' }
            }
            else { & $set 'a second command after `&`' }
        }
        elseif ($c -eq '|' -and $next -eq '|') { & $set 'an `||` chain' }
        elseif ($c -eq '`') { & $set 'a backtick (bash runs the command it holds)' }
        elseif ($c -eq '$' -and $next -eq '(') { & $set 'a `$( )` (a command run inside the line)' }
        elseif (($c -eq '<' -or $c -eq '>') -and $next -eq '(') { & $set 'a process substitution `<( )` or `>( )`' }
        elseif ($ps -and $c -eq '@' -and $next -eq '(') { & $set 'an `@( )` (a command run inside the line)' }
        elseif ($ps -and $c -eq '$' -and $next -eq '{') {
            $end = $s.IndexOf('}', $i)
            if ($end -lt 0) { & $set 'a `${` left open'; $end = $n - 1 }
            $body = $s.Substring($i, $end - $i + 1)
            if ($body -match '[\\/]') { & $set ('a path in `${{ }}` ({0}: PowerShell reads or writes that file)' -f $body) }
            [void]$b.Append($body); $i = $end + 1; $prevCh = '}'; $prevNs = '}'; continue
        }
        elseif ($c -eq '(') { & $set $(if ($ps) { 'a `( )` (PowerShell runs the command inside the line)' } else { 'a subshell `( )`' }) }
        elseif ($ps -and $c -eq '{') { & $set 'a script block or a hashtable `{ }`' }
        [void]$b.Append($c); $i++
        $prevCh = $c
        if ($c -notmatch '^\s$') { $prevNs = $c }
    }
    return [pscustomobject]@{ blank = $b.ToString(); found = $st.found }
}

# Quoted text never counts: a commit message, a here-string, a pattern; the lines joined.
function Blank([string]$s, [string]$tool = 'Bash') { return (Join-Lines (Read-Line $s $tool).blank $tool) }

# A continuation (the shell's escape before the line break: a backslash in Bash, a backtick in
# PowerShell; either when no tool is given) and a pipe across lines are one line.
function Join-Lines([string]$s, [string]$tool = '') {
    $esc = switch ($tool) { 'Bash' { '\\' } 'PowerShell' { '`' } default { '[\\`]' } }
    $s = [regex]::Replace($s, $esc + '(?:\r\n?|\n)\s*', ' ')
    $s = [regex]::Replace($s, '\|\s*(?:\r\n?|\n)\s*', '| ')
    return $s
}

# The programs that run a command given to them as text, and PowerShell's encoded command.
$Runners = @('eval', 'iex', 'invoke-expression', 'start-process', 'saps', 'start', 'invoke-command', 'icm', 'start-job', 'sajb', 'invoke-item', 'ii')
function Find-Chain([string]$cmd, [string]$tool = 'Bash') {
    $r = Read-Line $cmd $tool
    $b = Join-Lines $r.blank $tool
    if ($b -match '(?<!\\);') { return 'a `;` chain' }
    if ($b -match '&&') { return 'an `&&` chain' }
    if ($b -match '\|\|') { return 'an `||` chain' }
    if ($b -match '(?i)\|\s*(ForEach-Object|Where-Object|%|\?|foreach|\{)') { return 'a pipe into a script block' }
    if ($b -match '(?i)\|\s*(sh|bash|zsh|powershell(\.exe)?|pwsh|cmd(\.exe)?|node|python3?|perl|iex|Invoke-Expression)\b') { return 'a pipe into an interpreter' }
    if ($b -match '(?im)^\s*(&\s*)?(for|foreach|while|until|do)\b') { return 'a loop' }
    if ($b -match '(?<!<)<<(?!<)') { return 'a heredoc' }
    if ($b -match '\S\s*(?:\r\n?|\n)\s*\S') { return 'a second line' }
    return $r.found
}

# Why the line is not one command, or nothing: the chain and the command inside the line (above),
# then a program that runs text as a command, and PowerShell's encoded command, in any segment, at
# any place a command starts (C-6.1): the first word, after the call operator or the dot, after a
# program that runs its next words (env, xargs, nohup ...), after an assignment; its name read
# however it is written (a backtick, a backslash or quotes inside the word, a path before it).
function Find-OneCommand([string]$cmd, [string]$tool = 'Bash') {
    $why = Find-Chain $cmd $tool
    if ($why) { return $why }
    foreach ($g in @(Split-Pipeline $cmd $tool)) {
        foreach ($name in @(Get-CommandNames $g)) {
            if ($name -in $Runners) { return ('{0}, a program that runs the text it is given as a command' -f $name) }
        }
        $in = @(Get-InnerArgs $g.args $g.tool)
        if (@(Get-ProgramForms $in | Where-Object { $_ -in @('powershell', 'pwsh') }).Count -and @(@(Get-Rest $in) | Where-Object { $_ -match '(?i)^[-/](e|ec|en\w*)(:.*)?$' }).Count) { return 'an encoded command (-EncodedCommand), a command no rule can read' }
    }
    return ''
}

# -- 2. The key files -------------------------------------------------------------------------
$KeyPattern = '(?i)(anthropic_key|mail_token|config[\\/]+token\b|[\\/][\w.-]*_token\b(?![\w.])|[\w-]\.pem\b|(^|[\s"''=\\/~])\.ssh([\\/\s"'']|$)|\bid_(rsa|ed25519|ecdsa|dsa)\b)'
function Test-KeyName([string]$text) { return [bool]($text -match $KeyPattern) }
# C-6.11: a key file named in pieces (quotes, a backtick or a backslash inside a word), a wildcard that can
# reach one, a read of a whole folder that holds one. A wildcard reaches a key by its name (its letters
# outside the wildcard, three at least, fit a key's name) or on the disk (a file it matches is one); a
# folder holds one when a key file sits directly in it. Listing a folder, or going there, reads nothing:
# a line that is only that is let through.
$KeySamples = @('anthropic_key', 'mail_token', 'x_token', 'x.pem', 'id_rsa', 'id_ed25519', 'id_ecdsa', 'id_dsa', '.ssh')
$Listers = @('cd', 'set-location', 'sl', 'chdir', 'pushd', 'push-location', 'popd', 'test-path', 'get-childitem', 'gci', 'ls', 'dir',
    'get-item', 'gi', 'resolve-path', 'rvpa', 'split-path', 'join-path')
function Test-Wild([string]$t) { return ($t.IndexOfAny([char[]]'*?') -ge 0) -or ($t -match '\[[^\]]+\]') }
# A word of the call compared as a wildcard where the hook looks on purpose for what it can reach (C-6.11,
# C-6.12). A malformed pattern (a bracket left open, a lone `[`) is compared with its brackets taken as
# text, as Bash's glob reads them: a decision, never a failure (C-6.8).
function ConvertTo-BracketText([string]$pattern) { return $pattern.Replace('`', '``').Replace('[', '`[').Replace(']', '`]') }
function Test-Like([string]$text, [string]$pattern) {
    try { return [bool]($text -like $pattern) } catch { }
    try { return [bool]($text -like (ConvertTo-BracketText $pattern)) } catch { return $false }
}
function Test-FolderHoldsKey([string]$full) {
    try {
        foreach ($e in @(Get-ChildItem -LiteralPath $full -Force -ErrorAction Stop)) { if (Test-KeyName $e.FullName) { return $true } }
    } catch { }
    return $false
}
function Get-KeyGlobReach([string]$t, [string]$base) {
    $w = (ConvertTo-WinPath $t).Replace('/', '\')
    $slash = $w.LastIndexOf('\')
    $leaf = if ($slash -ge 0) { $w.Substring($slash + 1) } else { $w }
    $folder = if ($slash -ge 0) { $w.Substring(0, $slash) } else { '' }
    $literal = $leaf -replace '[*?]|\[[^\]]*\]', ''
    if ($literal.Length -ge 3) {
        foreach ($k in $KeySamples) { if (Test-Like $k $leaf) { return ('a wildcard that can reach a key file ({0}, like {1})' -f $t, $k) } }
        $folderLeaf = if ($folder) { ($folder -split '\\')[-1] } else { '' }
        if ((Test-Like $folderLeaf 'config') -and (Test-Like 'token' $leaf)) { return ('a wildcard that can reach a key file ({0}, like config/token)' -f $t) }
    }
    # A word no path can be (a grep pattern holding `|` or `"`) reaches no file on the disk (C-6.8).
    if (-not (Test-PathWord $w)) { return '' }
    try {
        $full = if ([System.IO.Path]::IsPathRooted($w)) { $w } else { Join-Path $base $w }
        # On purpose a wildcard here: the files it reaches on the disk. A malformed pattern: its brackets as text.
        $hits = @()
        try { $hits = @(Get-Item -Path $full -Force -ErrorAction SilentlyContinue) }
        catch { try { $hits = @(Get-Item -Path (ConvertTo-BracketText $full) -Force -ErrorAction SilentlyContinue) } catch { $hits = @() } }
        foreach ($h in $hits) {
            if (Test-KeyName $h.FullName) { return ('a wildcard reaching a key file ({0})' -f $h.FullName) }
        }
    } catch { }
    return ''
}
function Find-KeyReach($segs, [string]$base) {
    $segs = @($segs)
    $listing = ($segs.Count -eq 1) -and (@(Get-ProgramForms $segs[0].args | Where-Object { $_ -in $Listers }).Count -gt 0)
    foreach ($g in $segs) {
        foreach ($w0 in @($g.args)) {
            $w = [string]$w0
            if ($w -match '^-[A-Za-z]+:(.+)$') { $w = $Matches[1] }
            $forms = @($w.Replace('`', ''), $w.Replace('`', '').Replace('\', ''))
            foreach ($f in $forms) { if (Test-KeyName $f) { return ('a key file named in pieces ({0})' -f $w) } }
            if (-not $w -or $w.StartsWith('-') -or $w -match '://' -or $w.IndexOf('$') -ge 0) { continue }
            if (Test-Wild $w) {
                $why = Get-KeyGlobReach $w.Replace('`', '') $base
                if ($why) { return $why }
                continue
            }
            if ($listing) { continue }
            $full = Resolve-Full $w $base
            if ($full -and (Test-PathQuiet $full -Container) -and (Test-FolderHoldsKey $full)) { return ('a read of a whole folder that holds a key file ({0})' -f $w) }
        }
    }
    return ''
}

# -- The words of a line ----------------------------------------------------------------------
# The line cut at its pipes into segments, each its text and its words: a word is its value with
# the quotes taken off, `q` when any part was quoted, `r` for a redirect (`>`, `>>`, `2>&1` ...).
function New-Segment { [pscustomobject]@{ text = (New-Object System.Text.StringBuilder); words = (New-Object System.Collections.ArrayList) } }
function Split-Pipeline([string]$s, [string]$tool = '') {
    $s = Join-Lines $s $tool
    $segs = New-Object System.Collections.ArrayList
    $seg = New-Segment
    [void]$segs.Add($seg)
    $cur = New-Object System.Text.StringBuilder
    $st = @{ in = $false; q = $false; start = -1 }
    # A word: its value (quotes off), whether a part was quoted, and its text as written (`raw`, for a variable).
    $flush = {
        if ($st.in) {
            $raw = if ($st.start -ge 0 -and $i -gt $st.start) { $s.Substring($st.start, $i - $st.start) } else { $cur.ToString() }
            [void]$seg.words.Add([pscustomobject]@{ v = $cur.ToString(); q = $st.q; r = ''; raw = $raw })
        }
        [void]$cur.Clear(); $st.in = $false; $st.q = $false; $st.start = -1
    }
    $i = 0; $n = $s.Length
    while ($i -lt $n) {
        $c = $s[$i]
        if ($st.start -lt 0 -and -not [char]::IsWhiteSpace($c) -and $c -ne '|' -and $c -ne '>') { $st.start = $i }
        if ($c -eq '@' -and $i + 1 -lt $n -and ($s[$i + 1] -eq "'" -or $s[$i + 1] -eq '"')) {
            $m = [regex]::Match($s.Substring($i), '^@([''"])(?:\r\n?|\n)([\s\S]*?)(?:\r\n?|\n)\1@')
            if ($m.Success) { [void]$cur.Append($m.Groups[2].Value); $st.in = $true; $st.q = $true; [void]$seg.text.Append($m.Value); $i += $m.Length; continue }
        }
        if ($c -eq "'") {
            $j = $i + 1
            while ($j -lt $n) {
                if ($s[$j] -eq "'") { if ($j + 1 -lt $n -and $s[$j + 1] -eq "'") { [void]$cur.Append("'"); $j += 2; continue }; break }
                [void]$cur.Append($s[$j]); $j++
            }
            $end = [Math]::Min($j + 1, $n)
            [void]$seg.text.Append($s.Substring($i, $end - $i)); $i = $end; $st.in = $true; $st.q = $true; continue
        }
        if ($c -eq '"') {
            $j = $i + 1
            while ($j -lt $n -and $s[$j] -ne '"') {
                if ($j + 1 -lt $n -and (($s[$j] -eq '`' -and $tool -ne 'Bash') -or ($s[$j] -eq '\' -and $tool -ne 'PowerShell' -and ($s[$j + 1] -eq '"' -or $s[$j + 1] -eq '\')))) { [void]$cur.Append($s[$j + 1]); $j += 2; continue }
                [void]$cur.Append($s[$j]); $j++
            }
            $end = [Math]::Min($j + 1, $n)
            [void]$seg.text.Append($s.Substring($i, $end - $i)); $i = $end; $st.in = $true; $st.q = $true; continue
        }
        if ($c -eq '|') {
            & $flush
            $seg = New-Segment
            [void]$segs.Add($seg)
            $i++; continue
        }
        if ($c -eq '>') {
            $fd = ''
            if ($st.in -and -not $st.q -and $cur.ToString() -match '^[0-9*&]$') { $fd = $cur.ToString(); [void]$cur.Clear(); $st.in = $false; $st.start = -1 }
            else { & $flush }
            $j = $i + 1; $op = '>'
            if ($j -lt $n -and $s[$j] -eq '>') { $op = '>>'; $j++ }
            $dup = ''
            # `>&1`, `>&-` a stream; `>&name` (Bash: both streams into a file) a file.
            if ($j -lt $n -and $s[$j] -eq '&') { $k = $j + 1; while ($k -lt $n -and $s[$k] -match '[0-9-]') { $k++ }; if ($k -gt $j + 1) { $dup = $s.Substring($j, $k - $j) } else { $op += '&' }; $j = $k }
            [void]$seg.words.Add([pscustomobject]@{ v = $fd + $op + $dup; q = $false; r = $(if ($dup) { 'dup' } else { 'file' }) })
            [void]$seg.text.Append($s.Substring($i, $j - $i)); $i = $j; continue
        }
        if ([char]::IsWhiteSpace($c)) { & $flush; [void]$seg.text.Append($c); $i++; continue }
        [void]$cur.Append($c); $st.in = $true; [void]$seg.text.Append($c); $i++
    }
    & $flush
    foreach ($g in $segs) {
        $words = @($g.words)
        $args_ = New-Object System.Collections.ArrayList
        $raws_ = New-Object System.Collections.ArrayList
        $targets = New-Object System.Collections.ArrayList
        for ($w = 0; $w -lt $words.Count; $w++) {
            if ($words[$w].r -eq 'dup') { continue }
            if ($words[$w].r -eq 'file') {
                if ($w + 1 -lt $words.Count -and -not $words[$w + 1].r) { [void]$targets.Add($words[$w + 1].v); $w++ } else { [void]$targets.Add('') }
                continue
            }
            [void]$args_.Add($words[$w].v)
            [void]$raws_.Add($words[$w].raw)
        }
        $g | Add-Member -NotePropertyName args -NotePropertyValue @($args_)
        $g | Add-Member -NotePropertyName raws -NotePropertyValue @($raws_)
        $g | Add-Member -NotePropertyName targets -NotePropertyValue @($targets)
        $g | Add-Member -NotePropertyName line -NotePropertyValue $g.text.ToString().Trim()
        $g | Add-Member -NotePropertyName tool -NotePropertyValue $tool
    }
    return $segs
}

# The program of a segment: its first word, a leading `&` or `.` skipped (apart or joined), as its shell
# reads the name: a backtick inside it dropped, in Bash a backslash dropped (an escape), in PowerShell a
# backslash a path's; the path and the extension off, lower case.
function Get-HeadIndex($argv) {
    $a = @($argv)
    if ($a.Count -gt 1 -and ($a[0] -eq '&' -or $a[0] -eq '.')) { return 1 }
    return 0
}
function ConvertTo-ProgramName([string]$p, [string]$tool = '') {
    $p = $p.Replace('`', '')
    if ($p.StartsWith('&')) { $p = $p.Substring(1) }
    if ($tool -eq 'Bash') { $p = ($p.Replace('\', '') -split '/')[-1] } else { $p = ($p -split '[\\/]')[-1] }
    $p = $p -replace '(?i)\.(exe|cmd|bat|com|ps1)$', ''
    return $p.ToLowerInvariant()
}
function Get-Program($argv, [string]$tool = '') {
    $a = @($argv)
    if (-not $a.Count) { return '' }
    return ConvertTo-ProgramName ([string]$a[(Get-HeadIndex $a)]) $tool
}
# The program's name as either shell would read it: a guard matches either (`r\m` is rm to Bash).
function Get-ProgramForms($argv) {
    $a = @($argv)
    if (-not $a.Count) { return @() }
    $w = [string]$a[(Get-HeadIndex $a)]
    return @(@((ConvertTo-ProgramName $w 'PowerShell'), (ConvertTo-ProgramName $w 'Bash')) | Select-Object -Unique)
}
function Get-Rest($argv) {
    $a = @($argv)
    $skip = (Get-HeadIndex $a) + 1
    if ($a.Count -le $skip) { return @() }
    return @($a[$skip..($a.Count - 1)])
}
# The programs that run their next words as a command, and the options of theirs that take a value: the
# command they run is judged as the call's own (a write, a delete, a runner, a grant).
$Wrappers = @('env', 'xargs', 'nohup', 'exec', 'sudo', 'time', 'nice', 'command', 'builtin', 'stdbuf', 'watch', 'cmd')
$WrapperValues = @{ 'xargs' = @('-I', '-i', '-n', '-L', '-l', '-P', '-d', '-E', '-e', '-s', '-a', '--max-args', '--max-procs', '--delimiter', '--arg-file', '--replace')
    'nice' = @('-n'); 'sudo' = @('-u', '-g', '-C', '-D'); 'env' = @('-u', '-C', '-S', '--unset', '--chdir', '--split-string'); 'watch' = @('-n', '-d'); 'stdbuf' = @('-i', '-o', '-e') }
# The index of the command a segment runs: past `&` or `.`, a leading assignment (`X=1`), and each wrapper with its options.
function Get-InnerStart($argv, [string]$tool = '') {
    $a = @($argv)
    $i = Get-HeadIndex $a
    for ($round = 0; $round -lt 8 -and $i -lt $a.Count; $round++) {
        $w = [string]$a[$i]
        if ($tool -ne 'PowerShell' -and $w -match '^[A-Za-z_]\w*=') { $i++; continue }
        $wrap = @(@((ConvertTo-ProgramName $w 'PowerShell'), (ConvertTo-ProgramName $w 'Bash')) | Where-Object { $_ -in $Wrappers } | Select-Object -First 1)
        if (-not $wrap.Count) { break }
        $wrap = $wrap[0]
        $vals = if ($WrapperValues.ContainsKey($wrap)) { $WrapperValues[$wrap] } else { @() }
        $j = $i + 1
        while ($j -lt $a.Count) {
            $x = [string]$a[$j]
            if ($wrap -eq 'cmd') { if ($x -match '^/[A-Za-z?](:\S*)?$') { $j++; continue }; break }
            if ($x -eq '--') { $j++; break }
            if ($x.StartsWith('-') -and $x -ne '-') { if ($x -cin $vals) { $j += 2 } else { $j++ }; continue }
            if ($wrap -eq 'env' -and $x -match '^[A-Za-z_]\w*=') { $j++; continue }
            if ($wrap -eq 'nice' -and $x -match '^[+-]?\d+$') { $j++; continue }
            break
        }
        $i = $j
    }
    return $i
}
function Get-InnerArgs($argv, [string]$tool = '') {
    $a = @($argv)
    $i = Get-InnerStart $a $tool
    if ($i -ge $a.Count) { return @() }
    return @($a[$i..($a.Count - 1)])
}
# The names at every place of a segment where a command starts: its first word, each wrapper's command,
# a word after an assignment (`$x = iex ...`, `$x=iex`).
function Get-CommandNames($seg) {
    $a = @($seg.args)
    $out = @()
    if (-not $a.Count) { return $out }
    $out += Get-ProgramForms $a
    $in = @(Get-InnerArgs $a $seg.tool)
    if ($in.Count) { $out += Get-ProgramForms $in }
    # After an assignment a quoted word is a value, not a command (`$x = 'iex'`).
    $r = @($seg.raws)
    for ($k = 0; $k -lt $a.Count; $k++) {
        $w = [string]$a[$k]
        if (($w -eq '=' -or $w -match '^\$[\w:{}.]+=$') -and $k + 1 -lt $a.Count) {
            $nr = if ($k + 1 -lt $r.Count) { [string]$r[$k + 1] } else { '' }
            if ($nr -notmatch '^[''"]') { $out += Get-ProgramForms @($a[($k + 1)..($a.Count - 1)]) }
        }
        elseif ($w -match '^\$[\w:{}.]+=(.+)$') {
            $val = $Matches[1]
            $wr = if ($k -lt $r.Count) { [string]$r[$k] } else { $w }
            if (-not ($wr -match '^\$[\w:{}.]+=(.)' -and $Matches[1] -match '[''"]')) { $out += Get-ProgramForms @($val) }
        }
    }
    return @($out | Select-Object -Unique)
}

# -- Paths ------------------------------------------------------------------------------------
function Get-Home { if ($env:USERPROFILE) { return $env:USERPROFILE.TrimEnd('\') }; return [Environment]::GetFolderPath('UserProfile') }
function Get-Base([string]$cwd) {
    if ($cwd) { $c = ConvertTo-WinPath $cwd; try { return [System.IO.Path]::GetFullPath($c) } catch { } }
    return [Environment]::CurrentDirectory
}
# The spellings of one folder made one: `/c/x` is `C:/x`, `~`, `$HOME`, `$env:USERPROFILE`, `%USERPROFILE%` the home folder.
function ConvertTo-WinPath([string]$t) {
    $h = Get-Home
    if ($t -match '^/([A-Za-z])(/.*)?$') { $t = $Matches[1] + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
    $t = [regex]::Replace($t, '^~(?=[\\/]|$)', $h.Replace('$', '$$'))
    $t = [regex]::Replace($t, '(?i)^(\$HOME|\$\{HOME\}|\$env:USERPROFILE|\$\{env:USERPROFILE\}|\$env:HOME|\$USERPROFILE|\$\{USERPROFILE\}|%USERPROFILE%)(?=[\\/]|$)', $h.Replace('$', '$$'))
    $t = [regex]::Replace($t, '(?i)^(\$env:TEMP|\$env:TMP|%TEMP%|%TMP%|\$TEMP|\$TMP)(?=[\\/]|$)', ([string]$env:TEMP).Replace('$', '$$'))
    $t = [regex]::Replace($t, '(?i)^(\$env:LOCALAPPDATA|%LOCALAPPDATA%|\$LOCALAPPDATA)(?=[\\/]|$)', ([string]$env:LOCALAPPDATA).Replace('$', '$$'))
    return $t
}
# A word that can be a path: none of the characters Windows refuses in one (`"`, `<`, `>`, `|`, a control
# character). Any other word is simply not a path where a path is looked for, never an error (C-6.8).
$BadPathChars = [System.IO.Path]::GetInvalidPathChars()
function Test-PathWord([string]$t) { return ($null -ne $t) -and ($t.IndexOfAny($BadPathChars) -lt 0) }
# Test-Path that answers false where the path cannot be reached: a network-looking path on a machine that
# looks it up on its network ("The network path was not found", an IOException). Any other failure is thrown
# again: the hook fails and the call is refused, as before.
function Test-PathQuiet([string]$p, [switch]$Container) {
    try {
        if ($Container) { return [bool](Test-Path -LiteralPath $p -PathType Container -ErrorAction Stop) }
        return [bool](Test-Path -LiteralPath $p -ErrorAction Stop)
    } catch {
        if (Test-Unreachable $_) { return $false }
        throw
    }
}
# An error that says a path cannot be reached: an IOException, itself or under the error it was wrapped in.
function Test-Unreachable($err) {
    $e = $err.Exception
    if ($e -is [System.Management.Automation.ActionPreferenceStopException] -and $e.ErrorRecord) { $e = $e.ErrorRecord.Exception }
    while ($e) {
        if ($e -is [System.IO.IOException]) { return $true }
        $e = $e.InnerException
    }
    return $false
}
function Resolve-Full([string]$t, [string]$base) {
    if (-not (Test-PathWord $t)) { return $null }
    $t = ConvertTo-WinPath $t
    if ($base) { $t = [regex]::Replace($t, '(?i)^(\$PWD|\$\{PWD\}|\$env:PWD)(?=[\\/]|$)', $base.Replace('$', '$$')) }
    try {
        if ([System.IO.Path]::IsPathRooted($t)) { return [System.IO.Path]::GetFullPath($t).TrimEnd('\') }
        return [System.IO.Path]::GetFullPath((Join-Path $base $t)).TrimEnd('\')
    } catch { return $null }
}
# A path form compared by no rule: an 8.3 short name, a stream suffix, a device or network path.
function Test-OddPath([string]$t) {
    if ($t -match '(?i)::\$|:\$DATA') { return $true }
    if ($t -match '(^|[\\/])[^\\/\s]{1,6}~\d') { return $true }
    if ($t -match '^(\\\\|//)') { return $true }
    return $false
}
function Test-Under([string]$full, [string]$folder) {
    $f = $folder.TrimEnd('\')
    return $full.Equals($f, [StringComparison]::OrdinalIgnoreCase) -or $full.StartsWith($f + '\', [StringComparison]::OrdinalIgnoreCase)
}

# The rows that guard a path: every folder above it holding a status.yaml, each table by its own rows
# (the row whose path is the longest prefix inside each), the strictest answer winning (C-4.4, C-6.12).
# An unreadable table answers as a locked row.
function Find-TableRoots([string]$full) {
    $out = @()
    $dir = Split-Path -Parent $full
    while ($dir) {
        if (Test-PathQuiet (Join-Path $dir 'status.yaml')) { $out += $dir }
        $parent = Split-Path -Parent $dir
        if (-not $parent -or $parent -eq $dir) { break }
        $dir = $parent
    }
    return $out
}
function Get-StateRank([string]$state) { switch ($state) { 'locked' { 3 } 'ask' { 2 } default { 1 } } }
function Get-Rows([string]$root) {
    $rows = @()
    try { $lines = Get-Content -LiteralPath (Join-Path $root 'status.yaml') -Encoding UTF8 -ErrorAction Stop }
    catch { return $null }
    foreach ($line in $lines) {
        if ($line -notmatch '^\s*([A-Za-z0-9_.-]+):\s*\{(.*)\}\s*$') { continue }
        $name = $Matches[1]; $body = $Matches[2]
        if ($body -notmatch 'path:\s*([^,}\s]+)') { continue }
        $path = $Matches[1].Trim('"', "'").Replace('\', '/').TrimEnd('/')
        if (-not $path -or $path -eq '-') { continue }
        $state = if ($body -match 'edits:\s*([A-Za-z]+)') { $Matches[1].ToLower() } else { 'open' }
        $rows += [pscustomobject]@{ name = $name; path = $path; state = $state; full = (Join-Path $root $path.Replace('/', '\')).TrimEnd('\') }
    }
    return , $rows
}
function Get-Row([string]$full) {
    $strictest = $null
    foreach ($root in @(Find-TableRoots $full)) {
        $rows = Get-Rows $root
        if ($null -eq $rows) { return [pscustomobject]@{ name = 'status.yaml unreadable'; state = 'locked' } }
        $best = $null
        foreach ($r in $rows) {
            if ((Test-Under $full $r.full) -and (-not $best -or $r.path.Length -gt $best.path.Length)) { $best = $r }
        }
        if ($best -and (-not $strictest -or (Get-StateRank $best.state) -gt (Get-StateRank $strictest.state))) { $strictest = $best }
    }
    return $strictest
}
# A path inside a .git folder, or a worktree's .git file (C-4.9, C-6.12): a segment `.git`.
function Test-GitPath([string]$t) {
    foreach ($seg in ($t -split '[\\/]')) { if ($seg.TrimEnd('.', ' ').Equals('.git', [StringComparison]::OrdinalIgnoreCase)) { return $true } }
    return $false
}
# The scripts the lists let run without asking, read once per folder in a call (data_folders.ps1).
$ListedCache = @{}
function Get-Listed([string]$full) {
    if (-not (Get-Command Get-ListedScripts -ErrorAction SilentlyContinue)) { return $null }
    $key = (Split-Path -Parent $full).ToLowerInvariant()
    if (-not $ListedCache.ContainsKey($key)) {
        $ListedCache[$key] = if ($HookRepo) { Get-ListedScripts $HookRepo @($full) } else { $null }
    }
    return $ListedCache[$key]
}
function Test-Listed([string]$full) {
    if (-not (Get-Command Test-ListedScript -ErrorAction SilentlyContinue)) { return ($full -match '(?i)\.(ps1|psm1|psd1|sh|bash|bat|cmd|py|js|mjs|cjs|rb|pl)$') }
    return (Test-ListedScript $full (Get-Listed $full))
}
# The owner's own rules of a clone, local/settings.own.json, whichever clone: they change what the hooks let
# through, so they change through Edit and Write only, where the edit guard asks.
function Test-OwnRulesFile([string]$full) { return [bool]($full -match '(?i)(^|\\)local\\settings\.own\.json$') }
# Why a path may not be written through the shell, or nothing.
function Get-Protection([string]$full) {
    $claude = Join-Path (Get-Home) '.claude'
    if (Test-Under $full $claude) { return '~/.claude' }
    if (Test-Under $full $GrantsRoot) { return 'the grant markers' }
    if (Test-KeyName $full) { return 'a key file' }
    if (Test-GitPath $full) { return 'a path inside a .git folder (git writes there, an agent never does)' }
    if (Test-OwnRulesFile $full) { return 'the owner''s own rules (local/settings.own.json: the install writes them into his settings, the hooks read them)' }
    $row = Get-Row $full
    if ($row -and $row.state -in @('ask', 'locked')) { return ('status.yaml row {0} ({1})' -f $row.name, $row.state) }
    if (Test-Listed $full) { return 'a script the lists let run without asking' }
    return ''
}
# The same for a word holding a wildcard: the folder its fixed part names, and every protected
# place that fixed part is a prefix of.
function Get-GlobProtection([string]$t, [string]$base) {
    $cut = $t.IndexOfAny([char[]]'*?')
    $fixed = $t.Substring(0, $cut)
    if (-not $fixed) { $fixed = '.\' }
    $full = Resolve-Full $fixed $base
    if (-not $full) { return 'a path the hook cannot read' }
    $why = Get-Protection $full
    if ($why) { return $why }
    $claude = Join-Path (Get-Home) '.claude'
    foreach ($p in @($claude, $GrantsRoot)) { if ($p.StartsWith($full, [StringComparison]::OrdinalIgnoreCase)) { return 'a wildcard reaching ~/.claude or the grant markers' } }
    # The owner's own rules: this repository's file under the fixed part, or a wildcard whose last name can be
    # settings.own.json in a folder named local.
    if ($HookRepo -and (Join-Path $HookRepo 'local\settings.own.json').StartsWith($full, [StringComparison]::OrdinalIgnoreCase)) { return 'a wildcard reaching the owner''s own rules' }
    $wOwn = (ConvertTo-WinPath $t).Replace('/', '\').TrimEnd('\')
    $partsOwn = @($wOwn -split '\\')
    $leafOwn = $partsOwn[-1]
    $parentOwn = if ($partsOwn.Count -ge 2) { $partsOwn[-2] } else { '' }
    if ((Test-Like 'settings.own.json' $leafOwn) -and ((Test-Like 'local' $parentOwn) -or $parentOwn.IndexOfAny([char[]]'*?') -ge 0)) { return 'a wildcard reaching the owner''s own rules' }
    foreach ($root in @(Find-TableRoots ($full + '\x'))) {
        $rows = Get-Rows $root
        if ($null -eq $rows) { return 'status.yaml unreadable' }
        foreach ($r in $rows) {
            if ($r.state -in @('ask', 'locked') -and $r.full.StartsWith($full, [StringComparison]::OrdinalIgnoreCase)) { return ('a wildcard reaching status.yaml row {0} ({1})' -f $r.name, $r.state) }
        }
    }
    # A wildcard whose first part could be `.git`, in a folder holding one.
    $w = (ConvertTo-WinPath $t).Replace('/', '\')
    $cut2 = $w.IndexOfAny([char[]]'*?')
    $slash = $w.LastIndexOf('\', $cut2)
    $folder = if ($slash -ge 0) { $w.Substring(0, $slash + 1) } else { '.\' }
    $segEnd = $w.IndexOf('\', $cut2)
    $seg = if ($segEnd -ge 0) { $w.Substring($slash + 1, $segEnd - $slash - 1) } else { $w.Substring($slash + 1) }
    $dirFull = Resolve-Full $folder $base
    if ($dirFull -and (Test-Like '.git' $seg) -and (Test-PathQuiet (Join-Path $dirFull '.git'))) { return 'a wildcard reaching a .git folder' }
    # The scripts the lists run without asking: one under the fixed part, or (the lists unreadable) any script file.
    $listed = Get-Listed ($full + '\x')
    if ($null -eq $listed -or -not $listed.ok) {
        $last = @($w -split '[\\/]')[-1]
        foreach ($e in @('.ps1', '.psm1', '.psd1', '.sh', '.bash', '.bat', '.cmd', '.py', '.js', '.mjs', '.cjs', '.rb', '.pl')) { if ((Test-Like ('x' + $e) $last) -or $last.EndsWith($e, [StringComparison]::OrdinalIgnoreCase)) { return 'a wildcard reaching a script file, the lists unreadable' } }
    } else {
        foreach ($p in @($listed.exact)) { if ($p.StartsWith($full, [StringComparison]::OrdinalIgnoreCase)) { return 'a wildcard reaching a script the lists let run without asking' } }
    }
    return ''
}
# Why a word of a writing command may not be written, or nothing.
function Get-WordProtection([string]$t, [string]$base) {
    if (-not $t) { return '' }
    if (Test-OddPath $t) { return ('an unusual path form ({0}: an 8.3 short name, a stream suffix, a device or network path)' -f $t) }
    if ($t -match '://') { return '' }
    if (Test-GitPath $t) { return 'a path inside a .git folder (git writes there, an agent never does)' }
    if ($t.IndexOfAny([char[]]'*?') -ge 0) { return Get-GlobProtection $t $base }
    $cands = @($t)
    $colon = if ($t.Length -gt 2) { $t.IndexOf(':', 2) } else { -1 }
    if ($colon -gt 1) { $cands += $t.Substring(0, $colon) }
    foreach ($c in $cands) {
        $full = Resolve-Full $c $base
        if (-not $full) { continue }
        $why = Get-Protection $full
        if ($why) { return $why }
    }
    return ''
}

# -- 3, 4, 5. Writes and deletes --------------------------------------------------------------
$Writers = @('set-content', 'sc', 'add-content', 'ac', 'out-file', 'tee-object', 'tee', 'copy-item', 'copy', 'cpi', 'cp',
    'move-item', 'move', 'mi', 'mv', 'new-item', 'ni', 'mkdir', 'md', 'rename-item', 'ren', 'rni', 'remove-item', 'ri', 'rm', 'rmdir', 'rd',
    'del', 'erase', 'clear-content', 'clc', 'set-item', 'si', 'new-itemproperty', 'set-itemproperty', 'export-csv', 'export-clixml',
    'expand-archive', 'compress-archive', 'invoke-webrequest', 'iwr', 'invoke-restmethod', 'irm', 'start-bitstransfer', 'curl', 'wget',
    'touch', 'ln', 'install', 'dd', 'truncate', 'sed', 'awk', 'pdftotext', 'tar', 'unzip', '7z', 'robocopy', 'xcopy', 'icacls',
    'attrib', 'chmod', 'chown', 'mklink', 'new-symlink')
$ValueOptions = @('-value', '-inputobject', '-encoding', '-itemtype', '-filter', '-include', '-exclude', '-type', '-delimiter', '-stream')
$Deleters = @('rm', 'rmdir', 'rd', 'del', 'erase', 'remove-item', 'ri')
# The options whose value a write judges apart (C-6.12): a copy's destination, the path a cmdlet names,
# a link's target, cp's target folder, sed's and awk's script given by an option.
$PathValueOptions = @('-path', '-literalpath', '-lp', '-pspath', '-destination', '-filepath', '-target', '-outfile', '-name',
    '-t', '--target-directory', '-o', '--output', '-e', '--expression', '--file')
$LinkTypes = '(?i)^(symboliclink|junction|hardlink)$'
# A PowerShell parameter named by its start (`-Dest` for `-Destination`), two letters at least.
function Test-OptStart([string]$opt, [string]$name, [int]$least = 2) {
    if (-not $opt.StartsWith('-') -or $opt.StartsWith('--')) { return $false }
    $o = $opt.Substring(1)
    return ($o.Length -ge $least) -and $name.Substring(1).StartsWith($o, [StringComparison]::OrdinalIgnoreCase)
}
# A variable in a word, outside single quotes, that the hook does not resolve (it resolves ~, $HOME,
# $PWD, $env:USERPROFILE and the folders ConvertTo-WinPath knows, at the word's start).
function Test-Unresolved([string]$v, [string]$raw, [string]$base) {
    $t = [regex]::Replace([string]$raw, "@'[\s\S]*?'@", '')
    $t = [regex]::Replace($t, "'[^']*'", '')
    $t = $t.Replace('`$', '').Replace('\$', '')
    if ($t -notmatch '\$[\w{(]|%\w+%') { return $false }
    $r = ConvertTo-WinPath $v
    if ($base) { $r = [regex]::Replace($r, '(?i)^(\$PWD|\$\{PWD\}|\$env:PWD)(?=[\\/]|$)', $base.Replace('$', '$$')) }
    return ($r -match '\$[\w{(]|%\w+%')
}
# The words of a writing command, each its value, its text as written and the option it is the value of.
function Get-WriteItems($rest, $raws, [string]$prog) {
    $items = New-Object System.Collections.ArrayList
    $rest = @($rest); $raws = @($raws)
    for ($i = 0; $i -lt $rest.Count; $i++) {
        $w = [string]$rest[$i]
        $raw = if ($i -lt $raws.Count) { [string]$raws[$i] } else { $w }
        if ($w -match '^(-{1,2}[A-Za-z][\w-]*)[:=](.*)$') {
            $name = $Matches[1].ToLowerInvariant(); $val = $Matches[2]
            if ($val -notmatch '^\$(true|false|null)$') { [void]$items.Add([pscustomobject]@{ v = $val; raw = $raw.Substring([Math]::Min($raw.Length, $Matches[1].Length + 1)); opt = $name }) }
            continue
        }
        if ($w.StartsWith('-') -and $w -ne '-') {
            $name = $w.ToLowerInvariant()
            $takes = ($name -in $ValueOptions) -or ($name -in $PathValueOptions) -or
                (Test-OptStart $name '-destination' 2) -or (Test-OptStart $name '-literalpath' 2) -or (Test-OptStart $name '-path' 2) -or (Test-OptStart $name '-value' 2) -or (Test-OptStart $name '-target' 2) -or (Test-OptStart $name '-itemtype' 2)
            if ($takes -and $i + 1 -lt $rest.Count -and -not ([string]$rest[$i + 1]).StartsWith('-')) {
                $rv = if ($i + 1 -lt $raws.Count) { [string]$raws[$i + 1] } else { [string]$rest[$i + 1] }
                [void]$items.Add([pscustomobject]@{ v = [string]$rest[$i + 1]; raw = $rv; opt = $name }); $i++
            } else { [void]$items.Add([pscustomobject]@{ v = ''; raw = ''; opt = $name }) }
            continue
        }
        if ($prog -in @('xcopy', 'robocopy') -and $w -match '^/') { continue }
        if ($prog -in @('rd', 'rmdir', 'del', 'erase', 'copy', 'mklink') -and $w -match '^/[A-Za-z?]$') { continue }
        [void]$items.Add([pscustomobject]@{ v = $w; raw = $raw; opt = '' })
    }
    return @($items)
}
# The words a write is judged by: where it writes. A copy writes only at its destination (C-6.12): the
# value of -Destination, else the last path (cp), the second (robocopy), all but the first (Copy-Item,
# xcopy); a protected file it only reads passes. Set-Content writes its path, not its value; sed and awk
# not their script; New-Item making a link writes its target too. Any other writer: every path it names.
function Get-WriteJudged([string]$prog, $items, [string]$tool) {
    $items = @($items)
    $named = @($items | Where-Object { $_.opt -and $_.v })
    $pos = @($items | Where-Object { -not $_.opt })
    $dot = [pscustomobject]@{ v = '.'; raw = '.'; opt = '' }
    $isPathOpt = { param($o) ($o -in @('-lp', '-pspath')) -or (Test-OptStart $o '-path' 2) -or (Test-OptStart $o '-literalpath' 2) }
    if ($prog -in @('copy-item', 'copy', 'cpi') -or ($prog -eq 'cp' -and $tool -eq 'PowerShell')) {
        $dest = @($named | Where-Object { Test-OptStart $_.opt '-destination' 2 })
        if ($dest.Count) { return $dest }
        $src = @($named | Where-Object { & $isPathOpt $_.opt })
        $out = if ($src.Count) { $pos } elseif ($pos.Count -gt 1) { @($pos[1..($pos.Count - 1)]) } else { @() }
        if (-not @($out).Count) { return @($dot) }
        return @($out)
    }
    if ($prog -eq 'cp') {
        $t = @($named | Where-Object { $_.opt -in @('-t', '--target-directory') })
        if ($t.Count) { return $t }
        if ($pos.Count) { return @($pos[-1]) }
        return @()
    }
    if ($prog -eq 'xcopy') { if ($pos.Count -gt 1) { return @($pos[1..($pos.Count - 1)]) }; return @($dot) }
    if ($prog -eq 'robocopy') { if ($pos.Count -gt 1) { return @($pos[1]) }; return @() }
    $judged = @($items | Where-Object { $_.v -and $_.opt -notin $ValueOptions -and -not (Test-OptStart $_.opt '-value' 2) -and -not (Test-OptStart $_.opt '-itemtype' 2) })
    if ($prog -in @('sed', 'awk')) {
        $scripts = @($items | Where-Object { $_.opt -in @('-e', '--expression', '-f', '--file') })
        $judged = @($judged | Where-Object { $_.opt -notin @('-e', '--expression') })
        if (-not $scripts.Count -and $pos.Count) { $first = $pos[0]; $judged = @($judged | Where-Object { -not [object]::ReferenceEquals($_, $first) }) }
    }
    if ($prog -in @('set-content', 'sc', 'add-content', 'ac')) {
        $paths = @($named | Where-Object { & $isPathOpt $_.opt })
        if ($paths.Count) { return $paths }
        if ($pos.Count) { return @($pos[0]) }
        return @()
    }
    if ($prog -in @('new-item', 'ni')) {
        $link = @($items | Where-Object { $_.v -match $LinkTypes }).Count -gt 0
        if ($link) { $judged += @($named | Where-Object { (Test-OptStart $_.opt '-value' 2) -or (Test-OptStart $_.opt '-target' 2) }) }
    }
    return $judged
}

function Get-WriteRefusal($seg, [string]$base) {
    foreach ($t in @($seg.targets)) {
        if ($t -in @('$null', '/dev/null', 'NUL', 'nul')) { continue }
        $why = Get-WordProtection $t $base
        if ($why) { return ('a redirect into {0}: refused; the owner''s files change through Write and Edit, where the edit guard asks' -f $why) }
        return 'a redirect into a file: write files with the Write or Edit tool, never with `>` (the edit guard sees those)'
    }
    # The command the segment runs, past a wrapper (env, xargs, cmd /c ...), by either shell's reading of its name.
    $all = @($seg.args); $allRaw = @($seg.raws)
    $start = Get-InnerStart $all $seg.tool
    if ($start -ge $all.Count) { return '' }
    $a = @($all[$start..($all.Count - 1)])
    $ra = if ($allRaw.Count -gt $start) { @($allRaw[$start..($allRaw.Count - 1)]) } else { @() }
    $prog = @(Get-ProgramForms $a | Where-Object { $_ -in $Writers } | Select-Object -First 1)
    if (-not $prog.Count) { return '' }
    $prog = $prog[0]
    $skip = (Get-HeadIndex $a) + 1
    $rest = if ($a.Count -gt $skip) { @($a[$skip..($a.Count - 1)]) } else { @() }
    $rawRest = if ($ra.Count -gt $skip) { @($ra[$skip..($ra.Count - 1)]) } else { @() }
    $items = Get-WriteItems $rest $rawRest $prog
    $isLink = ($prog -in @('ln', 'mklink', 'new-symlink')) -or (($prog -in @('new-item', 'ni')) -and @($items | Where-Object { $_.v -match $LinkTypes }).Count)
    foreach ($it in @(Get-WriteJudged $prog $items $seg.tool)) {
        if (Test-Unresolved $it.v $it.raw $base) { return ('{0} writes to {1}, a path the hook cannot read (a variable it does not resolve; it resolves ~, $HOME, $PWD, $env:USERPROFILE): write the path out' -f $prog, $it.raw) }
        $why = Get-WordProtection $it.v $base
        if ($why) {
            if ($isLink) { return ('{0} makes a link with {1}: refused as a write there is; the change goes through Edit or Write, where the edit guard asks' -f $prog, $why) }
            return ('{0} names {1}: a shell write there is refused; the change goes through Edit or Write, where the edit guard asks' -f $prog, $why)
        }
    }
    return ''
}

# C-6.18: a reading program that writes when it carries an option or a second file, judged as a write
# whatever the lists allow for its reading form. sort writes the file of -o / --output (`-o<file>`,
# `-o <file>`, `-uo <file>`, `--output=<file>`, `--output <file>`, `--out` and any other start of the
# name, anywhere on the line, until `--`); in PowerShell `sort` alone is Sort-Object, which writes
# nothing, and only a native sort (`sort.exe`, a path) is read so, its `/o` and `/output` too. uniq
# writes its second operand that is not an option (`uniq <in> <out>`, `-` the standard streams).
# Toward a protected path: deny, as any shell write; a target the hook cannot read: deny; elsewhere:
# ask, from the hook itself. Nothing when the segment writes no file this way.
$SortValueShort = 'ktST'
$SortValueLong = @('key', 'field-separator', 'buffer-size', 'temporary-directory', 'parallel', 'batch-size', 'compress-program', 'files0-from', 'random-source')
$UniqValueShort = 'fsw'
$UniqValueLong = @('skip-fields', 'skip-chars', 'check-chars')
function Test-LongStart([string]$name, [string[]]$names) {
    if (-not $name) { return $false }
    foreach ($x in $names) { if ($x.StartsWith($name, [StringComparison]::Ordinal)) { return $true } }
    return $false
}
function Get-OutputTargets([string]$prog, $rest, $raws, [bool]$native) {
    $r = @($rest); $rw = @($raws)
    $out = New-Object System.Collections.ArrayList
    $operands = New-Object System.Collections.ArrayList
    $ended = $false
    $valueShort = if ($prog -eq 'sort') { $SortValueShort } else { $UniqValueShort }
    $valueLong = if ($prog -eq 'sort') { $SortValueLong } else { $UniqValueLong }
    $add = { param($list, $k, $v, $how) [void]$list.Add([pscustomobject]@{ v = [string]$v; raw = $(if ($k -lt $rw.Count) { [string]$rw[$k] } else { [string]$v }); how = $how }) }
    for ($i = 0; $i -lt $r.Count; $i++) {
        $w = [string]$r[$i]
        if (-not $ended -and $w -eq '--') { $ended = $true; continue }
        if (-not $ended -and $w.StartsWith('--')) {
            $parts = $w.Substring(2) -split '=', 2
            $name = $parts[0]
            if ($prog -eq 'sort' -and (Test-LongStart $name @('output'))) {
                if ($parts.Count -eq 2) { & $add $out $i $parts[1] ('--' + $name + '=') }
                elseif ($i + 1 -lt $r.Count) { & $add $out ($i + 1) $r[$i + 1] ('--' + $name); $i++ }
                continue
            }
            if ($parts.Count -eq 1 -and (Test-LongStart $name $valueLong)) { $i++ }
            continue
        }
        if (-not $ended -and $w.Length -gt 1 -and $w.StartsWith('-')) {
            $letters = $w.Substring(1)
            for ($j = 0; $j -lt $letters.Length; $j++) {
                $c = [string]$letters[$j]
                if ($prog -eq 'sort' -and $c -ceq 'o') {
                    $val = $letters.Substring($j + 1)
                    if ($val) { & $add $out $i $val '-o' }
                    elseif ($i + 1 -lt $r.Count) { & $add $out ($i + 1) $r[$i + 1] '-o'; $i++ }
                    break
                }
                if ($valueShort.IndexOf($c, [StringComparison]::Ordinal) -ge 0) {
                    if ($j -eq $letters.Length - 1) { $i++ }
                    break
                }
            }
            continue
        }
        if (-not $ended -and $native -and $prog -eq 'sort' -and $w -match '(?i)^/o(utput)?$') {
            if ($i + 1 -lt $r.Count) { & $add $out ($i + 1) $r[$i + 1] $w; $i++ }
            continue
        }
        [void]$operands.Add($i)
    }
    if ($prog -eq 'uniq' -and $operands.Count -ge 2) {
        $k = $operands[1]
        if ([string]$r[$k] -ne '-') { & $add $out $k $r[$k] 'a second file' }
    }
    return @($out)
}
function Get-OutputWrite($seg, [string]$base) {
    $all = @($seg.args); $allRaw = @($seg.raws)
    if (-not $all.Count) { return $null }
    $start = Get-InnerStart $all $seg.tool
    if ($start -ge $all.Count) { return $null }
    $a = @($all[$start..($all.Count - 1)])
    $ra = if ($allRaw.Count -gt $start) { @($allRaw[$start..($allRaw.Count - 1)]) } else { @() }
    $prog = @(Get-ProgramForms $a | Where-Object { $_ -in @('sort', 'uniq') } | Select-Object -First 1)
    if (-not $prog.Count) { return $null }
    $prog = $prog[0]
    $h = Get-HeadIndex $a
    # PowerShell's own `sort` is the alias of Sort-Object, which writes nothing; past a wrapper (cmd /c,
    # env) or written with an extension or a folder, the program is the native one.
    if ($seg.tool -eq 'PowerShell' -and $start -eq (Get-HeadIndex $all)) {
        $w = ([string]$a[$h]).Replace('`', '').TrimStart('&').Trim()
        if ($prog -eq 'sort' -and $w -ieq 'sort') { return $null }
    }
    $rest = if ($a.Count -gt $h + 1) { @($a[($h + 1)..($a.Count - 1)]) } else { @() }
    $rawRest = if ($ra.Count -gt $h + 1) { @($ra[($h + 1)..($ra.Count - 1)]) } else { @() }
    $asked = $null
    foreach ($t in @(Get-OutputTargets $prog $rest $rawRest ($seg.tool -eq 'PowerShell'))) {
        if ($t.v -in @('$null', '/dev/null', 'NUL', 'nul')) { continue }
        if (Test-Unresolved $t.v $t.raw $base) { return (Get-Verdict 'deny' ('{0} writes with {1} to {2}, a path the hook cannot read (a variable it does not resolve; it resolves ~, $HOME, $PWD, $env:USERPROFILE): write the path out' -f $prog, $t.how, $t.raw)) }
        $why = Get-WordProtection $t.v $base
        if ($why) { return (Get-Verdict 'deny' ('{0} writes with {1} into {2}: a shell write there is refused; the change goes through Edit or Write, where the edit guard asks' -f $prog, $t.how, $why)) }
        if (-not $asked) { $asked = Get-Verdict 'ask' ('{0} writes the file {1} with {2}: a shell write, asked whatever the lists allow for reading with {0} (C-6.18); to read, call it without {2}; to make a file, use Write' -f $prog, $t.v, $t.how) }
    }
    return $asked
}

# A root: a drive, the home folder, the users' folder, the folder holding the repositories, Windows.
function Test-Root([string]$t, [string]$base) {
    if ($t -match '^[A-Za-z]:[\\/]?\*?$' -or $t -match '^/\*?$' -or $t -match '^/[A-Za-z]/?\*?$') { return $true }
    $w = $t
    if ($w.IndexOfAny([char[]]'*?') -ge 0) { $w = $w.Substring(0, $w.IndexOfAny([char[]]'*?')); if (-not $w) { $w = '.' } }
    # A word no path can be deletes no root; any other word the hook cannot resolve is taken as one.
    if (-not (Test-PathWord $w)) { return $false }
    $full = Resolve-Full $w $base
    if (-not $full) { return $true }
    $h = Get-Home
    $roots = @($h, (Split-Path -Parent $h), $env:SystemRoot)
    if ($HookRepo) { $roots += (Split-Path -Parent $HookRepo) }
    if ($full -match '^[A-Za-z]:\\?$') { return $true }
    foreach ($r in $roots) { if ($r -and $full.Equals($r.TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase)) { return $true } }
    return $false
}
# A recursive flag: --recursive, a short group holding r (-r, -rf, -fr, -Rf), PowerShell's -Recurse and
# its abbreviations (`:$true` after it too), cmd's /s.
function Test-RecurseFlag([string]$w) {
    $short = ($w -match '^-[A-Za-z]{0,3}[rR][A-Za-z]{0,3}$') -and ($w.Length -le 5) -and ($w -notmatch '(?i)^-fo')
    return $short -or ($w -ceq '--recursive') -or ($w -match '(?i)^-r(e(c(u(r(s(e)?)?)?)?)?)?(:\$?true)?$') -or ($w -match '(?i)^/s$')
}
# C-6.13: the command read past a wrapper (xargs, env, cmd /c ...) and by either shell's reading of its
# name (`r\m`, `"rm"`, an alias); a root among its paths, or reaching it through the pipe: a root named
# by a segment before it (`Get-Item C:\ | Remove-Item -Recurse`), or the call's folder when that segment
# names no path.
function Get-DeleteRefusal($seg, [string]$base, $before = @()) {
    $a = @(Get-InnerArgs $seg.args $seg.tool)
    $prog = @(Get-ProgramForms $a | Where-Object { $_ -in $Deleters } | Select-Object -First 1)
    if (-not $prog.Count) { return '' }
    $prog = $prog[0]
    $rest = @(Get-Rest $a)
    $recurse = @($rest | Where-Object { Test-RecurseFlag ([string]$_) }).Count -gt 0
    if (-not $recurse) { return '' }
    foreach ($w0 in $rest) {
        $w = [string]$w0
        if ($w -match '^-[A-Za-z]+:(.+)$' -and $w -notmatch '(?i):\$?(true|false)$') { $w = $Matches[1] }
        elseif ($w.StartsWith('-')) { continue }
        if ($prog -in @('rd', 'rmdir', 'del', 'erase') -and $w -match '^/[A-Za-z]$') { continue }
        if (Test-Root $w $base) { return ('{0}: a recursive delete of a root ({1}) is refused, whatever the flags'' order and however the command is written' -f $prog, $w) }
    }
    foreach ($p in @($before)) {
        $words = @($p.args)
        $named = $false
        for ($k = 0; $k -lt $words.Count; $k++) {
            $w = [string]$words[$k]
            if ($w.StartsWith('-')) { continue }
            if ($k -gt (Get-HeadIndex $words)) { $named = $true }
            if ((Resolve-Full $w $base) -and (Test-Root $w $base)) { return ('{0}: a recursive delete fed a root ({1}) through the pipe is refused' -f $prog, $w) }
        }
        if (-not $named -and (Test-Root '.' $base)) { return ('{0}: a recursive delete fed the call''s folder, a root, through the pipe is refused' -f $prog) }
    }
    return ''
}

# -- 6. Git -----------------------------------------------------------------------------------
# The repositories a plain push of the agent's own may go to: `env.METHOD_PUSH_REPOS` of the
# lists file of this hook's repository,
# `;`-separated, `<METHOD>` in it that repository's folder; each resolved through its junctions.
# Missing or unreadable: none, every push asks. The owner's own file (local/settings.own.json beside the
# lists, Get-OwnEnvValue of data_folders.ps1) naming METHOD_PUSH_REPOS: its value in place of the lists'; that
# reader missing while the own file is there: none, every push asks.
function Get-OwnRepos {
    try {
        if (-not $HookRepo) { return @() }
        $f = Join-Path $HookRepo 'claude-code\lists\settings.user.json'
        if (-not (Test-PathQuiet $f)) { return @() }
        $s = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json
        $ownValue = $null
        if (Get-Command Get-OwnEnvValue -ErrorAction SilentlyContinue) { $ownValue = Get-OwnEnvValue $HookRepo 'METHOD_PUSH_REPOS' }
        elseif (Test-PathQuiet (Join-Path $HookRepo 'local\settings.own.json')) { return @() }
        $raw = if ($ownValue) { $ownValue.value } elseif ($s.env -and (@($s.env.PSObject.Properties.Name) -contains 'METHOD_PUSH_REPOS')) { [string]$s.env.METHOD_PUSH_REPOS } else { '' }
        $v = $raw.Replace('<METHOD>', $HookRepo.Replace('\', '/'))
        return @($v -split ';' | Where-Object { $_.Trim() } | ForEach-Object { Resolve-RealPath (ConvertTo-WinPath $_.Trim()) })
    } catch { return @() }
}
function Find-GitTop([string]$dir) {
    if (-not $dir -or -not (Test-PathQuiet $dir)) { return $null }
    while ($dir) {
        if (Test-PathQuiet (Join-Path $dir '.git')) { return $dir.TrimEnd('\') }
        $parent = Split-Path -Parent $dir
        if (-not $parent -or $parent -eq $dir) { return $null }
        $dir = $parent
    }
    return $null
}
function Get-Verdict([string]$decision, [string]$reason) { return [pscustomobject]@{ decision = $decision; reason = $reason } }
function Ask([string]$why) { return Get-Verdict 'ask' ('git: {0}; a prompt (claude-code/lists/README.md, git by what it does)' -f $why) }
function Allow([string]$verb) { return Get-Verdict 'allow' ('git {0}: a read or a local change, let through by the shell hook' -f $verb) }
# A flag among the words: one of the long forms, or a single-dash group holding one of the letters (case kept).
function Test-Flag($words, [string[]]$long, [string]$letters) {
    foreach ($w in @($words)) {
        foreach ($l in $long) { if ($w -ceq $l -or $w.StartsWith($l + '=', [StringComparison]::Ordinal)) { return $true } }
        if ($letters -and $w -cmatch '^-[A-Za-z]+$') { foreach ($ch in $letters.ToCharArray()) { if ($w.Substring(1).IndexOf($ch) -ge 0) { return $true } } }
    }
    return $false
}
function Get-Positional($words) { return @(@($words) | Where-Object { $_ -and -not $_.StartsWith('-') }) }

$GitReads = @('status', 'log', 'diff', 'show', 'blame', 'annotate', 'rev-parse', 'rev-list', 'ls-files', 'ls-tree', 'cat-file', 'describe',
    'shortlog', 'grep', 'merge-base', 'name-rev', 'for-each-ref', 'show-ref', 'check-ignore', 'check-attr', 'count-objects', 'whatchanged',
    'cherry', 'range-diff', 'diff-tree', 'diff-files', 'diff-index', 'help', 'version', 'show-branch', 'var')

# C-6.15: git takes any unambiguous start of an option's name (`--forc`, `--mirr`, `--amen`), so an allow
# stands only when every option of the call is on this list for its sub-command, written whole. A spec:
# `--name` a flag (no value), `--name=o` a value after `=` or none, `--name=r` a value after `=` or in the
# next word; `-x` a short flag, `-x=o` a value joined to it or none, `-x=r` joined or the next word; `-<n>`
# a count (`-5`). Short flags group (`-sb`). The list holds no option that forces, deletes on the remote,
# rewrites history, sets a configuration, runs another program or opens an editor. Anything else asks.
$GitDiffOpts = '-p -u --patch -s --no-patch --raw --patch-with-raw --patch-with-stat -t --indent-heuristic --no-indent-heuristic ' +
    '--minimal --patience --histogram --anchored=r --diff-algorithm=r --stat=o --stat-width=r --stat-name-width=r --stat-count=r ' +
    '--stat-graph-width=r --compact-summary --numstat --shortstat -X=o --dirstat=o --cumulative --dirstat-by-file=o --summary -z ' +
    '--name-only --name-status --submodule=o --color=o --no-color --color-moved=o --no-color-moved --color-moved-ws=r --no-color-moved-ws ' +
    '--word-diff=o --word-diff-regex=r --color-words=o --no-renames --renames --rename-empty --no-rename-empty --check --ws-error-highlight=r ' +
    '--full-index --binary --abbrev=o --no-abbrev -B=o --break-rewrites=o -M=o --find-renames=o -C=o --find-copies=o --find-copies-harder ' +
    '-D --irreversible-delete -l=r --diff-filter=r -S=r -G=r --find-object=r --pickaxe-all --pickaxe-regex --skip-to=r --rotate-to=r -R ' +
    '--relative=o --no-relative -a --text --ignore-cr-at-eol --ignore-space-at-eol -b --ignore-space-change -w --ignore-all-space ' +
    '--ignore-blank-lines -I=r --ignore-matching-lines=r --inter-hunk-context=r -W --function-context --exit-code --quiet --no-ext-diff ' +
    '--textconv --no-textconv --ignore-submodules=o --src-prefix=r --dst-prefix=r --no-prefix --default-prefix --line-prefix=r ' +
    '--ita-invisible-in-index --ita-visible-in-index -U=o --unified=r --cached --staged --merge-base --no-index --base --ours --theirs -<n>'
$GitLogOpts = '--follow --no-follow --decorate=o --no-decorate --decorate-refs=r --decorate-refs-exclude=r --clear-decorations --source ' +
    '--mailmap --no-mailmap --use-mailmap --no-use-mailmap --full-diff --log-size -L=r -n=r --max-count=r --skip=r --since=r --after=r ' +
    '--since-as-filter=r --until=r --before=r --author=r --committer=r --grep-reflog=r --grep=r --all-match --invert-grep -i ' +
    '--regexp-ignore-case --basic-regexp -E --extended-regexp -F --fixed-strings -P --perl-regexp --remove-empty --merges --no-merges ' +
    '--min-parents=r --max-parents=r --no-min-parents --no-max-parents --first-parent --exclude-first-parent-only --not --all --branches=o ' +
    '--tags=o --remotes=o --glob=r --exclude=r --reflog --alternate-refs --single-worktree --ignore-missing --bisect --cherry-mark ' +
    '--cherry-pick --left-only --right-only --cherry -g --walk-reflogs --merge --boundary --simplify-by-decoration --show-pulls ' +
    '--full-history --dense --sparse --simplify-merges --ancestry-path=o --date-order --author-date-order --topo-order --reverse ' +
    '--no-walk=o --do-walk --pretty=o --format=r --abbrev-commit --no-abbrev-commit --oneline --encoding=r --expand-tabs=o ' +
    '--no-expand-tabs --notes=o --no-notes --show-notes=o --relative-date --date=r --parents --children --left-right --graph ' +
    '--show-linear-break=o -c --cc --dd --remerge-diff --no-diff-merges --diff-merges=r --combined-all-paths -m -r --root -<n>'
$GitBlameOpts = '-b --root --show-stats -L=r -l -t -S=r --reverse --first-parent -p --porcelain --line-porcelain --incremental ' +
    '--encoding=r --contents=r --date=r --progress --no-progress -M=o -C=o --ignore-rev=r --ignore-revs-file=r --color-lines ' +
    '--color-by-age -c --score-debug -f --show-name -n --show-number -s -e --show-email -w --abbrev=o'
$GitDiffPlumbing = '-r -t --root --stdin -m -c --cc -s -v --no-commit-id --pretty=o --format=r --always --merge-base --cached -q --combined-all-paths'
$GitOptionSpecs = @{
    'status'       = '-s --short -b --branch --show-stash --porcelain=o --long -v --verbose -u=o --untracked-files=o --ignore-submodules=o ' +
                     '--ignored=o -z --column=o --no-column --ahead-behind --no-ahead-behind --renames --no-renames --find-renames=o'
    'log'          = $GitDiffOpts + ' ' + $GitLogOpts
    'show'         = $GitDiffOpts + ' ' + $GitLogOpts
    'whatchanged'  = $GitDiffOpts + ' ' + $GitLogOpts
    'reflog'       = $GitDiffOpts + ' ' + $GitLogOpts
    'diff'         = $GitDiffOpts
    'diff-tree'    = $GitDiffOpts + ' ' + $GitDiffPlumbing
    'diff-files'   = $GitDiffOpts + ' ' + $GitDiffPlumbing
    'diff-index'   = $GitDiffOpts + ' ' + $GitDiffPlumbing
    'range-diff'   = $GitDiffOpts + ' ' + $GitLogOpts + ' --creation-factor=r --no-dual-color'
    'blame'        = $GitBlameOpts
    'annotate'     = $GitBlameOpts
    'rev-list'     = $GitLogOpts + ' --count --objects --objects-edge --header --timestamp --quiet --disk-usage=o --in-commit-order ' +
                     '--no-object-names --object-names --bisect-all --bisect-vars --use-bitmap-index'
    'shortlog'     = $GitLogOpts + ' -n --numbered -s --summary -e --email --group=r --committer -w=o'
    'rev-parse'    = '--abbrev-ref=o --verify --short=o --show-toplevel --git-dir --absolute-git-dir --git-common-dir --is-inside-work-tree ' +
                     '--is-inside-git-dir --is-bare-repository --is-shallow-repository --show-prefix --show-cdup ' +
                     '--show-superproject-working-tree --symbolic --symbolic-full-name --quiet -q --all --branches=o --tags=o --remotes=o ' +
                     '--glob=r --exclude=r --sq --sq-quote --not --revs-only --no-revs --flags --no-flags --default=r --prefix=r --since=r ' +
                     '--until=r --after=r --before=r --git-path=r --local-env-vars --path-format=r --resolve-git-dir=r ' +
                     '--show-object-format=o --show-ref-format --disambiguate=r'
    'ls-files'     = '-c --cached -d --deleted -m --modified -o --others -i --ignored -s --stage -u --unmerged -k --killed --resolve-undo ' +
                     '--directory --no-empty-directory --eol --deduplicate -x=r --exclude=r -X=r --exclude-from=r --exclude-per-directory=r ' +
                     '--exclude-standard --error-unmatch --with-tree=r -t -v -f --full-name --recurse-submodules --abbrev=o --debug ' +
                     '--format=r -z --sparse'
    'ls-tree'      = '-d -r -t -l --long -z --name-only --name-status --object-only --full-name --full-tree --abbrev=o --format=r'
    'cat-file'     = '-t -s -e -p --batch=o --batch-check=o --batch-command=o --batch-all-objects --buffer --follow-symlinks --unordered ' +
                     '--allow-unknown-type --mailmap --use-mailmap --no-mailmap -z -Z --path=r'
    'describe'     = '--all --tags --contains --abbrev=o --candidates=r --exact-match --debug --long --match=r --exclude=r --always ' +
                     '--first-parent --dirty=o --broken=o'
    'grep'         = '--cached --no-index --untracked --no-exclude-standard --exclude-standard --recurse-submodules -a --text --textconv ' +
                     '--no-textconv -i --ignore-case -I --max-depth=r -r --recursive --no-recursive -w --word-regexp -v --invert-match -h -H ' +
                     '--full-name -E --extended-regexp -G --basic-regexp -P --perl-regexp -F --fixed-strings -n --line-number --column -l ' +
                     '--files-with-matches --name-only -L --files-without-match -z --null -o --only-matching -c --count --color=o --no-color ' +
                     '--break --heading -p --show-function -C=r -A=r -B=r --context=r --after-context=r --before-context=r -W ' +
                     '--function-context --threads=r -f=r -e=r --and --or --not --all-match -q --quiet -m=r --max-count=r -<n>'
    'merge-base'   = '--all --octopus --independent --is-ancestor --fork-point'
    'name-rev'     = '--tags --refs=r --exclude=r --all --annotate-stdin --name-only --no-undefined --always'
    'for-each-ref' = '--count=r --shell --perl --python --tcl --sort=r --format=r --color=o --points-at=r --merged=o --no-merged=o ' +
                     '--contains=o --no-contains=o --ignore-case --omit-empty --exclude=r --include-root-refs'
    'show-ref'     = '--head --branches --heads --tags -d --dereference -s --hash=o --verify --abbrev=o -q --quiet --exclude-existing=o --exists'
    'check-ignore' = '-q --quiet -v --verbose --stdin -z -n --non-matching --no-index'
    'check-attr'   = '-a --all --cached --stdin -z --source=r'
    'count-objects' = '-v --verbose -H --human-readable'
    'cherry'       = '-v --abbrev=o'
    'help'         = '-a --all -g --guides'
    'version'      = '--build-options'
    'show-branch'  = '-a --all -r --remotes --current --topo-order --date-order --sparse --more=r --list --merge-base --independent ' +
                     '--no-name --sha1-name --topics -g --reflog=o --color=o --no-color'
    'var'          = '-l'
    'symbolic-ref' = '-q --quiet --short --no-recurse'
    'remote'       = '-v --verbose --push --all'
    'tag'          = '-l --list -n=o --sort=r --contains=o --no-contains=o --merged=o --no-merged=o --points-at=r --column=o --no-column ' +
                     '--format=r -i --ignore-case --omit-empty --color=o'
    'stash'        = $GitDiffOpts + ' ' + $GitLogOpts + ' --include-untracked --only-untracked'
    'add'          = '-n --dry-run -v --verbose -u --update -A --all --no-all --ignore-removal --no-ignore-removal -N --intent-to-add ' +
                     '--refresh --ignore-errors --ignore-missing --sparse --renormalize --chmod=r --pathspec-from-file=r --pathspec-file-nul'
    'commit'       = '-m=r --message=r -F=r --file=r -a --all -q --quiet -v --verbose -s --signoff --no-signoff --allow-empty ' +
                     '--allow-empty-message --cleanup=r --no-edit --author=r --date=r --status --no-status --dry-run --short --branch ' +
                     '--porcelain --long -z -u=o --untracked-files=o --only -o -i --include --trailer=r --pathspec-from-file=r ' +
                     '--pathspec-file-nul --verify'
    'merge'        = '--no-ff --ff --ff-only -m=r --message=r -F=r --file=r --no-edit --commit --no-commit --squash --no-squash --stat -n ' +
                     '--no-stat --log=o --no-log --signoff --no-signoff -q --quiet -v --verbose --progress --no-progress --continue --verify ' +
                     '--rerere-autoupdate --no-rerere-autoupdate --into-name=r'
    'fetch'        = '--all --append --atomic --dry-run -j=r --jobs=r --multiple -p --prune --no-tags -t --tags -q --quiet -v --verbose ' +
                     '--progress --no-progress --show-forced-updates --no-show-forced-updates --porcelain --no-write-fetch-head ' +
                     '--write-fetch-head --negotiation-tip=r --no-recurse-submodules -4 -6 --ipv4 --ipv6'
    'pull'         = '--ff-only -q --quiet -v --verbose --progress --no-progress --stat -n --no-stat --no-rebase --no-edit --no-commit ' +
                     '--commit --no-tags -t --tags -p --prune --dry-run --all --verify --no-recurse-submodules -4 -6 --ipv4 --ipv6 --log=o --no-log'
    'worktree'     = '-b=r --detach -d --checkout --no-checkout --lock --reason=r -q --quiet --no-track --guess-remote --no-guess-remote ' +
                     '--porcelain -v --verbose --expire=r -z -n --dry-run'
    'branch'       = '-d --delete -m --move -c --copy -a --all -r --remotes -l --list -v --verbose -q --quiet --abbrev=o --no-abbrev ' +
                     '--column=o --no-column --sort=r --merged=o --no-merged=o --contains=o --no-contains=o --points-at=r --format=r ' +
                     '--color=o --no-color -i --ignore-case --omit-empty --show-current --no-track --create-reflog'
    'switch'       = '-c=r --create=r -d --detach --guess --no-guess -q --quiet --progress --no-progress --no-track'
    'checkout'     = '-b=r -q --quiet --progress --no-progress --detach --guess --no-guess --no-track --no-overwrite-ignore'
    'push'         = '-n --dry-run -q --quiet -v --verbose --progress --no-progress --porcelain --atomic --no-atomic --no-signed ' +
                     '--follow-tags --no-follow-tags --tags --verify -o=r --push-option=r --thin --no-thin -4 -6 --ipv4 --ipv6'
}
# The specs as tables, the names compared with their case.
$GitOptions = @{}
foreach ($verb in $GitOptionSpecs.Keys) {
    $t = New-Object System.Collections.Hashtable ([StringComparer]::Ordinal)
    foreach ($spec in ($GitOptionSpecs[$verb] -split '\s+')) {
        if (-not $spec) { continue }
        $kind = 'f'
        if ($spec -match '^(.+)=([or])$') { $spec = $Matches[1]; $kind = $Matches[2] }
        $t[$spec] = $kind
    }
    $GitOptions[$verb] = $t
}
# The first option of a git call's words not on the sub-command's list, written whole; nothing when all are.
function Get-GitOptionMiss([string]$verb, $words) {
    $t = $GitOptions[$verb]
    $w_ = @($words)
    $ends = $false
    for ($i = 0; $i -lt $w_.Count; $i++) {
        $w = [string]$w_[$i]
        if ($ends) { continue }
        if ($w -ceq '--' -or $w -ceq '--end-of-options') { $ends = $true; continue }
        if ($w -eq '-' -or -not $w.StartsWith('-')) { continue }
        if (-not $t) { return $w }
        $nextFree = ($i + 1 -lt $w_.Count) -and -not ([string]$w_[$i + 1]).StartsWith('-')
        if ($w.StartsWith('--')) {
            $eq = $w.IndexOf('=')
            $name = if ($eq -ge 0) { $w.Substring(0, $eq) } else { $w }
            if (-not $t.ContainsKey($name)) { return $w }
            $kind = $t[$name]
            if ($eq -ge 0 -and $kind -eq 'f') { return $w }
            if ($eq -lt 0 -and $kind -eq 'r' -and $nextFree) { $i++ }
            continue
        }
        if ($w -match '^-\d+$') { if ($t.ContainsKey('-<n>')) { continue }; return $w }
        $letters = $w.Substring(1)
        for ($j = 0; $j -lt $letters.Length; $j++) {
            $o = '-' + $letters[$j]
            if (-not $t.ContainsKey($o)) { return $w }
            $kind = $t[$o]
            if ($kind -eq 'f') { continue }
            # A value: the rest of the group, else (when required) the next word.
            if ($j + 1 -ge $letters.Length -and $kind -eq 'r' -and $nextFree) { $i++ }
            break
        }
    }
    return ''
}

# git's decision on the whole line: the verb's, and an allow kept only when the line is that one git
# call (no chain, no command inside it, git its first program, nothing after it but read-only filters).
function Get-GitDecision([string]$line, [string]$tool, [string]$cwd) {
    $why = Find-OneCommand $line $tool
    if ($why) { return Get-Verdict 'deny' ('one command per call: this line holds {0}; a git call is judged alone' -f $why) }
    $segs = @(Split-Pipeline $line $tool)
    if ((Get-Program $segs[0].args) -ne 'git') { return Ask 'git not the first program of the line' }
    $v = Get-GitVerb $segs[0].args $cwd
    if ($v.decision -ne 'allow') { return $v }
    for ($k = 1; $k -lt $segs.Count; $k++) {
        if ((Get-Program $segs[$k].args) -notin $Filters) { return Ask ('piped into {0}, not a read-only filter' -f (Get-Program $segs[$k].args)) }
    }
    $dv = Get-GitDataVerdict $segs $line $cwd
    if ($dv) { return $dv }
    return $v
}

# C-5.15, C-4.12: a git call that changes something in a data folder (data_folders.ps1, the lists' data folders and
# open folders, the owner's own file's values first) asks, so the asks hook sees it and never grants it; in an open
# folder of one, `add` and `commit` carrying a path inside it are let through as anywhere else. The reads stay let
# through. The data folders' value absent: as before (the asks hook grants nothing then).
$script:HookDataRead = $false
$script:HookFolders = $null
$script:HookOpen = @()
# The data folders and their open folders, read once (data_folders.ps1, the owner's own file's values first).
function Get-HookData {
    if ($script:HookDataRead) { return }
    $script:HookDataRead = $true
    if ($HookRepo -and (Get-Command Get-DataFolders -ErrorAction SilentlyContinue)) {
        $script:HookFolders = Get-DataFolders $HookRepo
        if ($null -ne $script:HookFolders) { $script:HookOpen = @(Get-DataOpen $HookRepo $script:HookFolders) }
    }
}
function Get-GitDataVerdict($segs, [string]$line, [string]$cwd) {
    if (-not (Get-Command Get-DataCall -ErrorAction SilentlyContinue)) { return $null }
    Get-HookData
    if (-not $script:HookFolders -or -not @($script:HookFolders).Count) { return $null }
    try {
        $base = Get-Base $cwd
        $git = Get-DataGitCall @(Get-Rest $segs[0].args) $base
        if (-not $git -or -not $git.verb -or $git.verb -cin $GitReads) { return $null }
        $words = @()
        foreach ($g in @($segs)) { $words += @($g.args) }
        $dc = Get-DataCall $line $words $base $script:HookFolders $script:HookOpen $git
    } catch { return Ask 'the data folders could not be judged for this call' }
    if ($dc.data) { return Ask ('{0} in a data folder: asked every time, never remembered (hooks C-5.15); an open folder of it takes add and commit with a path inside it' -f $git.verb) }
    return $null
}

# The verb's decision (Get-GitVerbBare), and an allow kept only when every option after the verb is on
# the hook's list for it, written whole (C-6.15).
function Get-GitVerb($argv, [string]$cwd) {
    $v = Get-GitVerbBare $argv $cwd
    if ($v.decision -ne 'allow') { return $v }
    $a = @(Get-Rest $argv)
    $i = 0
    while ($i -lt $a.Count) {
        if ($a[$i] -ceq '-C') { $i += 2; continue }
        if ($a[$i].StartsWith('-')) { $i++; continue }
        break
    }
    if ($i -ge $a.Count) { return $v }
    $verb = $a[$i]
    $rest = @()
    if ($i + 1 -lt $a.Count) { $rest = @($a[($i + 1)..($a.Count - 1)]) }
    $miss = Get-GitOptionMiss $verb $rest
    if ($miss) { return Ask ('git {0} {1}: an option not on the hook''s list for {0}, written whole (git takes a shortened option name too)' -f $verb, $miss) }
    return $v
}

function Get-GitVerbBare($argv, [string]$cwd) {
    $a = @(Get-Rest $argv)
    $dir = Get-Base $cwd
    $i = 0
    while ($i -lt $a.Count) {
        $t = $a[$i]
        if ($t -ceq '-C') {
            if ($i + 1 -ge $a.Count) { return Ask 'git -C with no folder' }
            $dir = Resolve-Full $a[$i + 1] $dir
            if (-not $dir) { return Ask ('a folder the hook cannot read ({0})' -f $a[$i + 1]) }
            $i += 2; continue
        }
        if ($t -cin @('--version', '--help', '-h')) { return Allow $t }
        if ($t -clike '-c*' -or $t -like '--config-env*' -or $t -like '--exec-path*' -or $t -like '--git-dir*' -or $t -like '--work-tree*' -or $t -like '--namespace*') {
            return Ask ('{0} gives a configuration or another repository for one call (an alias, a pager or a hook can run code)' -f $t)
        }
        if ($t -cin @('--no-pager', '-P', '--no-optional-locks', '--literal-pathspecs', '--no-replace-objects', '-p', '--paginate')) { $i++; continue }
        if ($t.StartsWith('-')) { return Ask ('{0}: an option before the verb' -f $t) }
        break
    }
    if ($i -ge $a.Count) { return Allow '' }
    $verb = $a[$i]
    $rest = @()
    if ($i + 1 -lt $a.Count) { $rest = @($a[($i + 1)..($a.Count - 1)]) }
    $pos = @(Get-Positional $rest)

    if ($verb -cin $GitReads) {
        if (Test-Flag $rest @('--output', '--ext-diff', '--open-files-in-pager') 'O') { return Ask ('{0} writing a file or running another program' -f $verb) }
        return Allow $verb
    }
    switch -CaseSensitive ($verb) {
        'reflog' { if (-not $pos.Count -or $pos[0] -cin @('show', 'exists')) { return Allow $verb }; return Ask ('reflog {0}' -f $pos[0]) }
        'symbolic-ref' { if ($pos.Count -le 1) { return Allow $verb }; return Ask 'symbolic-ref setting a reference' }
        'remote' { if (-not $pos.Count -or $pos[0] -ceq 'get-url') { return Allow $verb }; return Ask ('remote {0}' -f $pos[0]) }
        'tag' { if (-not $rest.Count -or $rest[0] -cin @('-l', '--list')) { return Allow $verb }; return Ask 'tag making or deleting a tag' }
        'stash' { if ($pos.Count -and $pos[0] -cin @('list', 'show')) { return Allow $verb }; return Ask 'stash changing the working tree' }
        'add' { return Allow $verb }
        'commit' {
            if (Test-Flag $rest @('--amend', '--no-verify') 'n') { return Ask 'commit --amend or --no-verify (a rewrite, or the hooks skipped)' }
            return Allow $verb
        }
        'merge' {
            if (Test-Flag $rest @('--no-verify') '') { return Ask 'merge --no-verify' }
            return Allow $verb
        }
        'fetch' {
            if (Test-Flag $rest @('--upload-pack') '') { return Ask 'fetch --upload-pack runs a program' }
            if ($pos.Count -and $pos[0] -cnotmatch '^[A-Za-z][A-Za-z0-9_-]*$') { return Ask ('fetch from an explicit address ({0})' -f $pos[0]) }
            if (@($pos | Where-Object { $_.StartsWith('+') }).Count) { return Ask 'fetch forcing a local reference (+ref)' }
            return Allow $verb
        }
        'pull' {
            if (-not (Test-Flag $rest @('--ff-only') '')) { return Ask 'pull without --ff-only (a merge or a rebase)' }
            if (Test-Flag $rest @('--upload-pack', '--rebase') '') { return Ask 'pull --rebase or --upload-pack' }
            if ($pos.Count -and $pos[0] -cnotmatch '^[A-Za-z][A-Za-z0-9_-]*$') { return Ask ('pull from an explicit address ({0})' -f $pos[0]) }
            return Allow $verb
        }
        'worktree' {
            if (Test-Flag $rest @('--force') 'f') { return Ask 'worktree --force (unsaved files lost)' }
            if ($pos.Count -and $pos[0] -cin @('list', 'add', 'prune', 'remove', 'move', 'lock', 'unlock', 'repair')) { return Allow ('worktree ' + $pos[0]) }
            return Ask 'worktree with an unknown sub-command'
        }
        'branch' {
            if (Test-Flag $rest @('--force') 'DMCf') { return Ask 'branch -D, -M, -C or --force (a branch lost or overwritten)' }
            return Allow $verb
        }
        'switch' {
            if (Test-Flag $rest @('--discard-changes', '--force') 'fC') { return Ask 'switch discarding changes or forcing a branch' }
            return Allow $verb
        }
        'checkout' {
            if ($rest -ccontains '--' -or $rest -ccontains '.' -or (Test-Flag $rest @('--force', '--patch', '--ours', '--theirs', '--merge', '--orphan') 'fBpm')) { return Ask 'checkout of files or a forced checkout (changes discarded)' }
            if (Test-Flag $rest @() 'b') { return Allow 'checkout -b' }
            if ($pos.Count -ne 1) { return Ask 'checkout of several names (files, maybe)' }
            if ((Test-PathWord $pos[0]) -and (Test-PathQuiet (Join-Path $dir $pos[0]))) { return Ask ('checkout {0}: a path of the working tree (its changes discarded)' -f $pos[0]) }
            return Allow $verb
        }
        'push' {
            if ($rest | Where-Object { $_ -like '--force*' -or $_ -like '--repo*' -or $_ -like '--receive-pack*' -or $_ -like '--exec*' }) { return Ask 'a force push, or another repository or program named' }
            if (Test-Flag $rest @('--mirror', '--delete', '--prune', '--no-verify') 'fd') { return Ask 'a force push, a delete or the hooks skipped' }
            $p = @()
            for ($k = 0; $k -lt $rest.Count; $k++) {
                if ($rest[$k] -cin @('-o', '--push-option')) { $k++; continue }
                if ($rest[$k].StartsWith('-')) { continue }
                $p += $rest[$k]
            }
            if (@($p | Where-Object { $_.StartsWith('+') -or $_.StartsWith(':') }).Count) { return Ask 'a force push (+ref) or a remote branch deleted (:ref)' }
            if ($p.Count -and $p[0] -cnotmatch '^[A-Za-z][A-Za-z0-9_-]*$') { return Ask ('a push to an explicit address ({0})' -f $p[0]) }
            $top = Find-GitTop $dir
            if (-not $top) { return Ask 'a push from a folder the hook does not find' }
            $real = Resolve-RealPath $top
            foreach ($own in @(Get-OwnRepos)) { if ($real.Equals($own, [StringComparison]::OrdinalIgnoreCase)) { return Allow 'push' } }
            return Ask ('a push of {0}, not a repository the lists name as the agent''s own' -f (Split-Path -Leaf $top))
        }
        default { return Ask ('{0} is not among the verbs the hook lets through' -f $verb) }
    }
}

# -- The decision -----------------------------------------------------------------------------
$Filters = @('select-object', 'select', 'select-string', 'sls', 'sort-object', 'measure-object', 'measure', 'out-string', 'format-table', 'ft',
    'format-list', 'fl', 'convertfrom-json', 'out-null', 'head', 'tail', 'grep', 'wc', 'uniq', 'cut', 'tr', 'findstr', 'cat')

# -- The grant, the command inside a command, the never-kinds ---------------------------------
# C-6.16: a call that RUNS grant.ps1, by any path, in either shell, its options in any order: a word whose
# file name is exactly grant.ps1 (any folder, either slash, quoted or not, any case) as the program itself
# (past a wrapper such as cmd /c), as the script powershell or pwsh is given by -File, or so inside the
# command powershell -Command, cmd /c or bash -c is handed. A word that only names it (git add, a read) is not.
function Test-GrantName([string]$w) {
    $f = $w.Replace('`', '').Trim().TrimStart('&').Replace('\', '/')
    return (($f -split '/')[-1]).Equals('grant.ps1', [StringComparison]::OrdinalIgnoreCase)
}
function Test-GrantCall($segs, [int]$depth = 0) {
    foreach ($g in @($segs)) {
        $a = @($g.args)
        if (-not $a.Count) { continue }
        foreach ($argv in @(, $a) + @(, @(Get-InnerArgs $a $g.tool))) {
            $argv = @($argv)
            if (-not $argv.Count) { continue }
            if (Test-GrantName ([string]$argv[(Get-HeadIndex $argv)])) { return $true }
            if (@(Get-ProgramForms $argv | Where-Object { $_ -in @('powershell', 'pwsh') }).Count) {
                $run = Get-PowerShellRun @(Get-Rest $argv)
                if ($run.kind -eq 'file' -and (Test-GrantName ([string]$run.script))) { return $true }
            }
        }
        $inner = Get-InnerCommand $g
        if ($inner -and $depth -lt 3 -and (Test-GrantCall @(Split-Pipeline $inner.text $inner.tool) ($depth + 1))) { return $true }
    }
    return $false
}
# PowerShell given a command, not a script (-Command, -EncodedCommand, or words with no -File), and the
# script of a -File: powershell.exe's options by any start of their names.
function Get-PowerShellRun($rest) {
    $r = @($rest)
    for ($i = 0; $i -lt $r.Count; $i++) {
        $w = [string]$r[$i]
        if (-not ($w.StartsWith('-') -or $w.StartsWith('/'))) { return [pscustomobject]@{ kind = 'command'; at = $i } }
        $name = ($w.Substring(1) -split ':', 2)[0].ToLowerInvariant()
        if (-not $name) { continue }
        if ($name -eq 'ep' -or ($name.StartsWith('ex') -and 'executionpolicy'.StartsWith($name)) -or ($name.StartsWith('w') -and 'windowstyle'.StartsWith($name)) -or
            ($name.StartsWith('v') -and 'version'.StartsWith($name)) -or ($name.StartsWith('in') -and 'inputformat'.StartsWith($name)) -or
            ($name.StartsWith('o') -and 'outputformat'.StartsWith($name)) -or ($name.StartsWith('conf') -and 'configurationname'.StartsWith($name)) -or
            ($name.StartsWith('psc') -and 'psconsolefile'.StartsWith($name)) -or ($name.StartsWith('setti') -and 'settingsfile'.StartsWith($name))) {
            if ($w.IndexOf(':') -lt 0) { $i++ }; continue
        }
        if ('file'.StartsWith($name)) { return [pscustomobject]@{ kind = 'file'; at = $i + 1; script = $(if ($i + 1 -lt $r.Count) { [string]$r[$i + 1] } else { '' }) } }
        if ('command'.StartsWith($name) -or 'encodedcommand'.StartsWith($name) -or $name -eq 'ec' -or $name -eq 'enc') { return [pscustomobject]@{ kind = 'command'; at = $i + 1 } }
    }
    return [pscustomobject]@{ kind = ''; at = $r.Count }
}
# The command a segment hands to another shell as text, to be judged as the call's own: cmd /c <rest>,
# bash -c <text>, powershell -Command <rest>. Nothing when there is none.
function Get-InnerCommand($seg) {
    $a = @($seg.args); $raw = @($seg.raws)
    $h = Get-HeadIndex $a
    if ($h -ge $a.Count) { return $null }
    $forms = @(Get-ProgramForms $a)
    if ($forms -contains 'cmd') {
        for ($i = $h + 1; $i -lt $a.Count; $i++) {
            if ([string]$a[$i] -match '(?i)^/[ck]$') { if ($i + 1 -lt $a.Count) { return [pscustomobject]@{ tool = 'PowerShell'; text = (@($raw[($i + 1)..($raw.Count - 1)]) -join ' ') } }; return $null }
        }
        return $null
    }
    if (@($forms | Where-Object { $_ -in @('bash', 'sh', 'zsh', 'dash', 'ksh') }).Count) {
        for ($i = $h + 1; $i -lt $a.Count; $i++) {
            $w = [string]$a[$i]
            if ($w -cmatch '^-[A-Za-z]*c[A-Za-z]*$') { if ($i + 1 -lt $a.Count) { return [pscustomobject]@{ tool = 'Bash'; text = [string]$a[$i + 1] } }; return $null }
            if (-not $w.StartsWith('-')) { return $null }
        }
        return $null
    }
    if (@($forms | Where-Object { $_ -in @('powershell', 'pwsh') }).Count) {
        $rest = @(Get-Rest $a)
        $run = Get-PowerShellRun $rest
        if ($run.kind -eq 'command' -and $run.at -lt $rest.Count) { return [pscustomobject]@{ tool = 'PowerShell'; text = (@($rest[$run.at..($rest.Count - 1)]) -join ' ') } }
    }
    return $null
}

# C-5.4, for the asks hook and grant.ps1: why a call is never granted, or nothing, each kind known however
# it is written (quotes, git's options before the verb, flags grouped, any name of an interpreter).
$Interpreters = @('python', 'python2', 'python3', 'py', 'pyw', 'pythonw', 'node', 'nodejs', 'deno', 'bun', 'perl', 'ruby', 'php', 'pwsh',
    'lua', 'wscript', 'cscript', 'mshta')
$NextWordRunners = @('cmd', 'env', 'xargs', 'nohup', 'exec', 'sudo', 'runas', 'time', 'nice', 'watch', 'command', 'builtin', 'stdbuf', 'wsl')
$Downloads = @('curl', 'wget', 'invoke-webrequest', 'iwr', 'invoke-restmethod', 'irm', 'start-bitstransfer', 'winget', 'choco', 'scoop',
    'rustup', 'npx', 'pip', 'pip3', 'pipx', 'install-module', 'install-package', 'install-script')
# An option of git's that is a start (one letter at least) of one of the names.
function Test-GitLong([string]$w, [string[]]$names, [int]$least = 1) {
    if (-not $w.StartsWith('--')) { return $false }
    $n = ($w.Substring(2) -split '=', 2)[0]
    if ($n.Length -lt $least) { return $false }
    foreach ($x in $names) { if ($x.StartsWith($n, [StringComparison]::Ordinal)) { return $true } }
    return $false
}
function Get-GitNever($rest) {
    $r = @($rest)
    $i = 0
    while ($i -lt $r.Count) {
        $t = [string]$r[$i]
        if ($t -ceq '-C') { $i += 2; continue }
        if ($t -cmatch '^-c' -or $t -like '--config-env*' -or $t -like '--exec-path*') { return 'git given a configuration for one call' }
        if ($t.StartsWith('-')) { $i++; continue }
        break
    }
    if ($i -ge $r.Count) { return '' }
    $verb = [string]$r[$i]
    $after = if ($i + 1 -lt $r.Count) { @($r[($i + 1)..($r.Count - 1)]) } else { @() }
    if ($verb -cin @('rebase', 'filter-branch', 'filter-repo')) { return ('git {0}, a history rewrite' -f $verb) }
    if ($verb -ceq 'clean') { return 'git clean' }
    if ($verb -ceq 'reset' -and @($after | Where-Object { Test-GitLong ([string]$_) @('hard') }).Count) { return 'git reset --hard' }
    if ($verb -ceq 'commit' -and @($after | Where-Object { Test-GitLong ([string]$_) @('amend') 2 }).Count) { return 'git commit --amend, a history rewrite' }
    if ($verb -ceq 'push') {
        foreach ($w0 in $after) {
            $w = [string]$w0
            if (Test-GitLong $w @('force', 'force-with-lease', 'force-if-includes', 'mirror', 'delete', 'prune')) { return 'a force push, a mirror or a remote branch deleted' }
            if ($w -cmatch '^-[A-Za-z]+$' -and $w -cmatch '[fd]') { return 'a force push or a remote branch deleted (a short flag)' }
            if (-not $w.StartsWith('-') -and ($w.StartsWith('+') -or $w.StartsWith(':'))) { return 'a force push (+ref) or a remote branch deleted (:ref)' }
        }
    }
    return ''
}
function Get-NeverReason([string]$cmd, [string]$tool = 'Bash') {
    if (Test-KeyName $cmd) { return 'a key file' }
    $segs = @(Split-Pipeline $cmd $tool)
    if (Test-GrantCall $segs) { return 'grant.ps1, the grant itself' }
    foreach ($g in $segs) {
        $a = @($g.args)
        if (-not $a.Count) { continue }
        foreach ($w in $a) { if ((Test-KeyName ([string]$w).Replace('`', '')) -or (Test-KeyName ([string]$w).Replace('`', '').Replace('\', ''))) { return 'a key file' } }
        $in = @(Get-InnerArgs $a $g.tool)
        $names = @(@(Get-ProgramForms $a) + @(Get-ProgramForms $in) | Select-Object -Unique)
        foreach ($n in $names) {
            if ($n -in $Interpreters) { return ('an interpreter ({0})' -f $n) }
            if ($n -in $NextWordRunners -or $n -in $Runners) { return ('a program that runs its next words as a command ({0})' -f $n) }
            if ($n -in $Downloads) { return ('a download or an install ({0})' -f $n) }
            if ($n -eq 'format-volume') { return 'Format-Volume' }
        }
        $p = @(Get-ProgramForms $in)
        $rest = @(Get-Rest $in)
        $first = if ($rest.Count) { [string]$rest[0] } else { '' }
        if ($p -contains 'powershell' -and (Get-PowerShellRun $rest).kind -eq 'command') { return 'powershell running a command (-Command, -EncodedCommand, or no -File)' }
        if (@($p | Where-Object { $_ -in @('bash', 'sh', 'zsh', 'dash', 'ksh') }).Count) {
            foreach ($w0 in $rest) {
                $w = [string]$w0
                if ($w -cmatch '^-[A-Za-z]*c[A-Za-z]*$') { return 'a shell running a command (-c)' }
                if (-not $w.StartsWith('-')) { break }
            }
        }
        if ($p -contains 'cargo' -and $first -cin @('add', 'install', 'update')) { return ('cargo {0}, an install' -f $first) }
        if ($p -contains 'npm') {
            $k = 0; if ($first -eq '--prefix' -and $rest.Count -gt 2) { $k = 2 }
            if ($rest.Count -gt $k -and [string]$rest[$k] -cin @('install', 'i', 'add', 'isntall', 'in', 'ins', 'inst', 'insta', 'instal')) { return 'npm install, an install' }
        }
        if (@($p | Where-Object { $_ -in @('yarn', 'pnpm') }).Count -and $first -cin @('add', 'install', 'i')) { return 'a package install' }
        if ($p -contains 'gem' -and $first -ceq 'install') { return 'gem install' }
        if ($p -contains 'git') { $why = Get-GitNever $rest; if ($why) { return $why } }
        if (@($p | Where-Object { $_ -in $Deleters }).Count -and @($rest | Where-Object { Test-RecurseFlag ([string]$_) }).Count) { return 'a recursive delete' }
    }
    return ''
}

# C-5.13, for the asks hook and grant.ps1: why a call is asked every time, the owner's yes covering that call
# only, or nothing. A call that deletes, moves or renames a file: the command by any of its names (rm, del,
# erase, rd, rmdir, ri, Remove-Item, mv, move, mi, Move-Item, ren, rename, rni, Rename-Item, unlink), however
# written (as C-6.13 reads a name: quotes, a backslash or a backtick inside it, a path, a module's name), in any
# segment of a pipe, past a wrapper and inside the command cmd /c, bash -c or powershell -Command is handed;
# robocopy given a flag that moves or deletes (/mov, /move, /purge, /mir); git rm, git mv, git clean, wherever
# git's options sit; and a run of prune.ps1 (the disk skill's remover), by any path, as the program or by -File.
$Removers = @('rm', 'del', 'erase', 'rd', 'rmdir', 'ri', 'remove-item', 'mv', 'move', 'mi', 'move-item', 'ren', 'rename', 'rni',
    'rename-item', 'unlink')
function Test-PruneName([string]$w) {
    $f = $w.Replace('`', '').Trim().TrimStart('&').Replace('\', '/')
    return (($f -split '/')[-1]).Equals('prune.ps1', [StringComparison]::OrdinalIgnoreCase)
}
function Get-OnceReason([string]$cmd, [string]$tool = 'Bash', [int]$depth = 0) {
    $segs = @(Split-Pipeline $cmd $tool)
    foreach ($g in $segs) {
        $a = @($g.args)
        if (-not $a.Count) { continue }
        foreach ($argv in @(, $a) + @(, @(Get-InnerArgs $a $g.tool))) {
            $argv = @($argv)
            if (-not $argv.Count) { continue }
            $forms = @(Get-ProgramForms $argv)
            $hit = @($forms | Where-Object { $_ -in $Removers } | Select-Object -First 1)
            if ($hit.Count) { return ('{0} deletes, moves or renames a file' -f $hit[0]) }
            $rest = @(Get-Rest $argv)
            if ($forms -contains 'robocopy' -and @($rest | Where-Object { [string]$_ -match '(?i)^[/-](mov|move|purge|mir)$' }).Count) { return 'robocopy moving or deleting files' }
            if (Test-PruneName ([string]$argv[(Get-HeadIndex $argv)])) { return 'prune.ps1, the disk skill''s remover' }
            if (@($forms | Where-Object { $_ -in @('powershell', 'pwsh') }).Count) {
                $run = Get-PowerShellRun $rest
                if ($run.kind -eq 'file' -and (Test-PruneName ([string]$run.script))) { return 'prune.ps1, the disk skill''s remover' }
            }
            if ($forms -contains 'git') {
                $i = 0
                while ($i -lt $rest.Count) {
                    $t = [string]$rest[$i]
                    if ($t -ceq '-C' -or $t -ceq '-c') { $i += 2; continue }
                    if ($t.StartsWith('-')) { $i++; continue }
                    break
                }
                if ($i -lt $rest.Count -and [string]$rest[$i] -cin @('rm', 'mv', 'clean')) { return ('git {0} deletes, moves or renames a file' -f $rest[$i]) }
            }
        }
        $inner = Get-InnerCommand $g
        if ($inner -and $depth -lt 3) {
            $why = Get-OnceReason $inner.text $inner.tool ($depth + 1)
            if ($why) { return $why }
        }
    }
    return ''
}

# C-7.2: a shell call that names a data folder by a path, or runs in one, asks, whatever the command. A word
# of the call is a path when it resolves, from the call's folder, to the folder, to something under it, to a
# folder that holds it, or is a wildcard that can reach it (data_folders.ps1's Get-DataPathReach: as text,
# junctions followed only for a path written outside every data folder); a value given to an option
# (`-Path:x`, `--file=x`) or to a name (`X=x`) is read as its own word; a quoted word with no slash, no drive
# and no `.`, `..` or `~` is text, never a path (a commit message naming the folder); a word holding a
# variable the hook does not resolve (it resolves `~`, `$HOME`, `$PWD`, `$env:USERPROFILE`, `$env:TEMP`,
# `$env:LOCALAPPDATA`), a URL, or a character no path can hold names no path. A listing or a search with no
# path given (ls, dir, Get-ChildItem, tree, find, grep, rg, findstr, Select-String, du) reads the call's folder:
# when that folder holds a data folder, it asks. The command another shell is handed is read the same way.
# Gives { data (the data folder, or $null); open (an open folder named, or $null); why }, or $null when the lists
# name no data folder.
$DataListers = @('ls', 'dir', 'gci', 'get-childitem', 'tree', 'find', 'rg', 'grep', 'egrep', 'fgrep', 'findstr', 'select-string', 'sls', 'du')
function Get-DataWordForms([string]$w, [string]$raw, [bool]$head, [string]$tool) {
    $w = $w.TrimStart('<')
    if (-not $w) { return @() }
    if ($w -match '^-{1,2}[A-Za-z][\w-]*[:=](.+)$') { $w = $Matches[1] }
    elseif ($w.StartsWith('-')) { return @() }
    elseif ($w -match '^[A-Za-z_][\w.-]*=(.+)$') { $w = $Matches[1] }
    $pathy = ($w -match '[\\/]') -or ($w -match '^[A-Za-z]:') -or ($w -in @('.', '..', '~'))
    if ($head -and -not $pathy) { return @() }
    if (-not $pathy -and $raw -match '^@?[''"]') { return @() }
    # In PowerShell `/c` is no drive, as Git Bash reads it: the folder `\c` of the current drive (cmd's `/c`, a switch).
    if ($tool -eq 'PowerShell' -and $w -match '^/[A-Za-z](/|$)') { $w = '\' + $w.Substring(1) }
    $forms = @($w)
    if ($w.IndexOf('`') -ge 0) { $forms += $w.Replace('`', '') }
    if ($tool -eq 'Bash' -and $w -match '\\[^\\/]') { $forms += [regex]::Replace($w, '\\([^\\/])', '$1') }
    return @($forms | Select-Object -Unique)
}
function Get-DataShellReach([string]$tool, [string]$cmd, [string]$cwd, [int]$depth = 0) {
    Get-HookData
    $folders = $script:HookFolders
    if (-not $folders -or -not @($folders).Count) { return $null }
    if (-not (Get-Command Get-DataPathReach -ErrorAction SilentlyContinue)) { return $null }
    $open = @($script:HookOpen)
    $base = Get-Base $cwd
    $res = [pscustomobject]@{ data = $null; open = $null; why = '' }
    $b = Get-DataPathReach $base '' $folders $open
    $baseHolds = $false
    if ($b.data) {
        if ($b.how -eq 'holds') { $baseHolds = $true }
        else { $res.data = $b.data; $res.why = ('this call runs in {0}, under the data folder {1}' -f $base, (Split-Path -Leaf $b.data)) }
    }
    elseif ($b.open) { $res.open = $b.open }
    foreach ($g in @(Split-Pipeline $cmd $tool)) {
        $a = @($g.args)
        if (-not $a.Count) { continue }
        $raws = @($g.raws)
        $h = Get-HeadIndex $a
        $explicit = $false
        # C-5.15: git in an open folder is that folder's only as add or commit with a path inside it; any other
        # git call there reads the data folder's repository.
        if ((Get-Program $a $tool) -eq 'git' -and (Get-Command Get-DataGitCall -ErrorAction SilentlyContinue)) {
            $gc = Get-DataGitCall @(Get-Rest $a) $base
            if ($gc) {
                $go = Find-DataOpenFull $gc.dir $open
                if ($go -and -not (Test-DataGitPaths $gc $go)) {
                    $res.data = $go.data; $res.why = ('this call runs git {0} in {1}, an open folder of the data folder {2}: only add and commit with a path inside it are that folder''s' -f $gc.verb, $go.label, (Split-Path -Leaf $go.data)); break
                }
            }
        }
        for ($k = 0; $k -lt $a.Count -and -not $res.data; $k++) {
            $raw = if ($k -lt $raws.Count) { [string]$raws[$k] } else { [string]$a[$k] }
            foreach ($f in @(Get-DataWordForms ([string]$a[$k]) $raw ($k -le $h) $tool)) {
                if ($f -match '://' -or -not (Test-PathWord $f)) { continue }
                $t = ConvertTo-WinPath $f
                $t = [regex]::Replace($t, '(?i)^(\$PWD|\$\{PWD\}|\$env:PWD)(?=[\\/]|$)', $base.Replace('$', '$$'))
                if ($t.IndexOf('$') -ge 0) { continue }
                if (($t -match '[\\/]') -or ($t -match '^[A-Za-z]:') -or ($t -in @('.', '..', '~'))) { $explicit = $true }
                $r = Get-DataPathReach $t $base $folders $open
                if ($r.data) {
                    $how = switch ($r.how) { 'holds' { 'a folder that holds' } 'pattern' { 'a wildcard that can reach' } default { 'a path under' } }
                    if ($r.through) { $how = 'through a junction or a link, ' + $how }
                    $res.data = $r.data; $res.why = ('this call names {0}: {1} the data folder {2}' -f $f, $how, (Split-Path -Leaf $r.data)); break
                }
                if ($r.odd) { $res.data = '?'; $res.why = ('this call names {0}: {1}, which no data folder can be compared with' -f $f, $r.odd); break }
                if ($r.open -and -not $res.open) { $res.open = $r.open }
            }
        }
        if ($res.data) { break }
        if ($baseHolds -and -not $explicit -and @(Get-ProgramForms $a | Where-Object { $_ -in $DataListers }).Count) {
            $res.data = $b.data; $res.why = ('this call lists or searches {0}, the folder it runs in, which holds the data folder {1}' -f $base, (Split-Path -Leaf $b.data)); break
        }
        $inner = Get-InnerCommand $g
        if ($inner -and $depth -lt 3) {
            $ir = Get-DataShellReach $inner.tool $inner.text $cwd ($depth + 1)
            if ($ir -and $ir.data) { $res.data = $ir.data; $res.why = ('inside the command {0} runs: {1}' -f (Get-Program $a), $ir.why); break }
            if ($ir -and $ir.open -and -not $res.open) { $res.open = $ir.open }
        }
    }
    return $res
}

# The decision, then C-7.2 and C-7.5: what the hook refuses or asks for stays, for its own reason first; a call
# it would let through or leave to the lists asks when it names a data folder by a path or runs in one. A
# builder's call naming an open folder of a data folder carries `builder`, the reason it is refused to a builder.
function Get-Decision([string]$tool, [string]$cmd, [string]$cwd, [int]$depth = 0) {
    $v = Get-DecisionCore $tool $cmd $cwd $depth
    if ($depth -gt 0 -or $v.decision -eq 'deny') { return $v }
    $reach = $null
    try { $reach = Get-DataShellReach $tool $cmd $cwd }
    catch { $reach = [pscustomobject]@{ data = '?'; open = $null; why = 'the data folders could not be judged for this call' } }
    if (-not $reach) { return $v }
    $why = ''
    if ($reach.data) {
        $why = ('{0}: the owner''s data, read only on his yes, asked every time and never remembered (hooks C-7.2)' -f $reach.why)
        if ($v.decision -ne 'ask') { $v = Get-Verdict 'ask' $why }
    }
    elseif ($reach.open) { $why = ('this call names {0}, an open folder of a data folder: a builder never reads or writes there (hooks C-7.5)' -f $reach.open.label) }
    if ($why) { $v | Add-Member -NotePropertyName builder -NotePropertyValue $why -Force }
    return $v
}
function Get-DecisionCore([string]$tool, [string]$cmd, [string]$cwd, [int]$depth = 0) {
    if (-not $HookRepo) { return Get-Verdict 'deny' 'the shell hook found no repository of its own (no method/ and local/ above its folder, none named by METHOD_REPO): every shell call is refused until it is found' }
    $found = Find-OneCommand $cmd $tool
    if ($found) {
        return Get-Verdict 'deny' ("one command per call: this line holds {0}. Rewrite as separate calls: a filter is a second call, a loop is a script under scripts/, a file goes through Write or Edit, a value is written out, not computed in the line." -f $found)
    }
    if (Test-KeyName $cmd) { return Get-Verdict 'deny' 'this call names a key or token file (a key, a *_token file, a .pem, ~/.ssh): refused whatever the command; the owner reads those himself' }
    $base = Get-Base $cwd
    $segs = @(Split-Pipeline $cmd $tool)
    $why = Find-KeyReach $segs $base
    if ($why) { return Get-Verdict 'deny' ('this call reaches a key or token file: {0}; refused whatever the command, the owner reads those himself' -f $why) }
    $outputAsk = $null
    for ($k = 0; $k -lt $segs.Count; $k++) {
        $g = $segs[$k]
        $before = if ($k -gt 0) { @($segs[0..($k - 1)]) } else { @() }
        $why = Get-DeleteRefusal $g $base $before
        if ($why) { return Get-Verdict 'deny' $why }
        $why = Get-WriteRefusal $g $base
        if ($why) { return Get-Verdict 'deny' $why }
        # C-6.18: sort -o, uniq <in> <out>: a write; refused toward a protected path, else asked below.
        $ow = Get-OutputWrite $g $base
        if ($ow -and $ow.decision -eq 'deny') { return $ow }
        if ($ow -and -not $outputAsk) { $outputAsk = $ow }
        # The command another shell is handed as text (cmd /c, bash -c, powershell -Command) is judged as the call's own.
        $inner = Get-InnerCommand $g
        if ($inner -and $depth -lt 3) {
            $v = Get-Decision $inner.tool $inner.text $cwd ($depth + 1)
            if ($v.decision -eq 'deny') { return Get-Verdict 'deny' ('inside the command {0} runs: {1}' -f (Get-Program $g.args), $v.reason) }
        }
    }
    if (Test-GrantCall $segs) { return Get-Verdict 'ask' 'grant.ps1 writes the grant markers: every run of it is the owner''s yes, whatever the lists allow (the shell hook asks itself, C-6.16)' }
    if ($outputAsk) { return $outputAsk }
    if ((Get-Program $segs[0].args) -eq 'git') { return Get-GitDecision $cmd $tool $cwd }
    for ($k = 1; $k -lt $segs.Count; $k++) {
        if ((Get-Program $segs[$k].args) -eq 'git') { return Ask 'git at the end of a pipe' }
    }
    return Get-Verdict '' ''
}

# C-6.19: for a builder's call (C-5.11), where the hook would ask it refuses instead, its reason followed by
# the builder's sentence (data_folders.ps1). What it lets through and what it refuses to anyone: unchanged.
# C-7.5: a builder's call naming an open folder of a data folder (`builder` on the verdict) is refused as well.
function Get-BuilderVerdict($v, [bool]$builder) {
    if (-not $builder -or $v.decision -eq 'deny') { return $v }
    $sentence = if ($BuilderSentence) { $BuilderSentence } else { 'This call is not part of your pass.' }
    if ($v.decision -eq 'ask') { return Get-Verdict 'deny' ('{0}. {1}' -f ([string]$v.reason).TrimEnd('.'), $sentence) }
    if ($v.PSObject.Properties.Name -contains 'builder' -and $v.builder) { return Get-Verdict 'deny' ('{0}. {1}' -f ([string]$v.builder).TrimEnd('.'), $sentence) }
    return $v
}
function Write-Decision($v) {
    if (-not $v.decision) { return }
    $answer = @{ hookSpecificOutput = @{ hookEventName = 'PreToolUse'; permissionDecision = $v.decision; permissionDecisionReason = $v.reason } }
    Write-Output ($answer | ConvertTo-Json -Compress -Depth 4)
}
# A refusal when the hook cannot judge: one line on the error stream, exit 2 (a block whatever the lists say).
function Stop-Refused([string]$why) {
    [Console]::Error.WriteLine(('one_command: refused, {0}' -f $why))
    exit 2
}

if ($Lib) { return }

if ($PSBoundParameters.ContainsKey('Command')) {
    Write-Decision (Get-Decision $Tool $Command $Cwd)
    exit 0
}

try {
    # The UTF-8 bytes Claude Code sends, never the console's code page (C-6.8): a typographic quote read
    # through the code page is three other letters, and its guard would never see it.
    $reader = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), (New-Object System.Text.UTF8Encoding($false)))
    $raw = $reader.ReadToEnd()
    if (-not $raw -or -not $raw.Trim()) { Stop-Refused 'the hook got no input' }
    try { $call = $raw | ConvertFrom-Json } catch { Stop-Refused 'the hook input is not JSON' }
    if ([string]$call.tool_name -notmatch '^(Bash|PowerShell)$') { exit 0 }
    if (-not $HookRepo) { Stop-Refused 'the repository of this hook not found (no method/ and local/ above its folder, none named by METHOD_REPO)' }
    if (-not $call.tool_input -or -not [string]$call.tool_input.command) { Stop-Refused 'a shell call with no command' }
    $builder = $false
    if (Get-Command Test-BuilderCall -ErrorAction SilentlyContinue) { $builder = [bool](Test-BuilderCall $call) }
    Write-Decision (Get-BuilderVerdict (Get-Decision ([string]$call.tool_name) ([string]$call.tool_input.command) ([string]$call.cwd)) $builder)
    exit 0
} catch {
    Stop-Refused ('the hook failed: ' + (($_.Exception.Message -split "`r?`n")[0]))
}
