<#
.SYNOPSIS
    The owner's own rules, local/settings.own.json of the clone: dot-sourced, it defines Read-OwnSettings,
    Get-OwnEntries, Merge-OwnSettings and Add-OwnEntries, and the text helpers they share. Read by the install
    (claude-code/install/sync-claude.ps1) and the lint (check-settings.ps1).

.DESCRIPTION
    The own file has the shape of a settings file and holds only what is the owner's: permissions.allow,
    permissions.ask, permissions.deny, his sentences for the auto mode (autoMode.allow, autoMode.soft_deny,
    autoMode.hard_deny) and env. Any other key (hooks among them, and any other key under autoMode) is named and
    left out. git never tracks it (.gitignore ignores local/ but its README and the logs' placeholder; the lint
    is red on any other file of local/ git tracks).
      Read-OwnSettings <path>       { state: none | bad | ok; why; obj; text }: no file, a file that does not
                                    parse as a JSON object, or the file read
      Read-OwnText <text>           the same for a text
      Get-OwnEntries <obj>          { rules: allow / ask / deny, each the strings in order; auto: allow /
                                    soft_deny / hard_deny, each the sentences in order; env: { name; value } in
                                    order; left: one line for each key or entry it does not read }
      Merge-OwnSettings <text> <entries> <repo> <skills>
                                    the lists' text (its placeholders written) with the owner's entries merged:
                                    each allow, ask and deny entry, then each sentence of the auto mode, added
                                    after the lists' own, one never twice; each env name added;
                                    METHOD_DATA_FOLDERS, METHOD_DATA_OPEN, METHOD_PUSH_REPOS and METHOD_DOC_HOSTS
                                    his value in place
                                    of the lists'; another env name the lists hold keeps the lists' value. His
                                    entries' placeholders written as the lists' are.
                                    { text; added: { list; text } in order (a sentence's list `autoMode.<name>`);
                                    carried: lines (a sentence cut at eighty characters); left: lines }
      Add-OwnEntries <text> <rules> <env>
                                    an own file's text with rules ({ list; text }, a sentence's list
                                    `autoMode.<name>`) and env values ({ name; value }) added after what it holds;
                                    '' for no file yet
    The texts are edited in place, never re-serialised: the file written reads as its source, with one entry a
    line where the source has one a line.

.NOTES
    Windows PowerShell 5.1. Reads and writes nothing itself. The source stays ASCII.
#>

. (Join-Path $PSScriptRoot 'placeholder.ps1')

$OwnLists = @('allow', 'ask', 'deny')
# The auto mode's lists of sentences the own file may hold, added after the lists' own.
$OwnAutoLists = @('allow', 'soft_deny', 'hard_deny')
# The env names whose value the owner's own file sets in place of the lists' (the hooks read them there too).
$OwnEnvNames = @('METHOD_DATA_FOLDERS', 'METHOD_DATA_OPEN', 'METHOD_PUSH_REPOS', 'METHOD_DOC_HOSTS')
$OwnJsonString = New-Object regex '\G"(?:[^"\\]|\\.)*"'

# --- reading ---------------------------------------------------------------------------------------------
function Read-OwnText([string] $Text) {
    $t = $Text.TrimStart([char] 0xFEFF)
    try {
        $o = $t | ConvertFrom-Json
        if ($o -is [System.Management.Automation.PSCustomObject]) { return @{ state = 'ok'; why = ''; obj = $o; text = $t } }
        return @{ state = 'bad'; why = 'not a JSON object'; obj = $null; text = $t }
    } catch {
        $m = ($_.Exception.Message -split "`r?`n")[0]
        if ($m.Length -gt 160) { $m = $m.Substring(0, 157) + '...' }
        return @{ state = 'bad'; why = $m; obj = $null; text = $t }
    }
}
function Read-OwnSettings([string] $Path) {
    if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) { return @{ state = 'none'; why = ''; obj = $null; text = '' } }
    try { $t = [IO.File]::ReadAllText($Path) } catch { return @{ state = 'bad'; why = 'it cannot be read'; obj = $null; text = '' } }
    return (Read-OwnText $t)
}

# One entry as a short text: cut at eighty characters.
function Get-OwnShort([string] $Text) {
    if ($Text.Length -gt 80) { return $Text.Substring(0, 77) + '...' }
    return $Text
}

# What the own file holds that the install reads, and a line for everything else.
function Get-OwnEntries($Obj) {
    $rules = @{ allow = @(); ask = @(); deny = @() }
    $auto = @{ allow = @(); soft_deny = @(); hard_deny = @() }
    $values = @()
    $left = @()
    foreach ($p in @($Obj.PSObject.Properties)) {
        if ($p.Name -ceq 'permissions') {
            if ($p.Value -isnot [System.Management.Automation.PSCustomObject]) { $left += 'permissions: not an object; none of it is read'; continue }
            foreach ($q in @($p.Value.PSObject.Properties)) {
                if ($OwnLists -ccontains $q.Name) {
                    if ($null -eq $q.Value -or $q.Value -is [string] -or $q.Value -isnot [System.Array]) { $left += ('permissions.{0}: not a list; none of it is read' -f $q.Name); continue }
                    foreach ($e in @($q.Value)) {
                        if ($e -is [string]) { $rules[$q.Name] += $e }
                        else { $left += ('permissions.{0}: {1}: not a text; left out' -f $q.Name, (Get-OwnShort (ConvertTo-Json -InputObject $e -Compress -Depth 10))) }
                    }
                }
                else { $left += ('permissions.{0}: the own file holds only allow, ask and deny of the permissions; left out' -f $q.Name) }
            }
        }
        elseif ($p.Name -ceq 'env') {
            if ($p.Value -isnot [System.Management.Automation.PSCustomObject]) { $left += 'env: not an object; none of it is read'; continue }
            foreach ($q in @($p.Value.PSObject.Properties)) {
                # The four names the hooks read, in any capitals, written as the lists write them (the hooks read them so).
                $name = $q.Name
                foreach ($known in $OwnEnvNames) { if ($name -eq $known) { $name = $known } }
                if ($q.Value -is [string]) { $values += @{ name = $name; value = [string] $q.Value } }
                else { $left += ('env.{0}: not a text; left out' -f $q.Name) }
            }
        }
        elseif ($p.Name -ceq 'hooks') { $left += 'hooks: a hook is never read from the own file; the hooks are the lists'' own; left out' }
        elseif ($p.Name -ceq 'autoMode') {
            if ($p.Value -isnot [System.Management.Automation.PSCustomObject]) { $left += 'autoMode: not an object; none of it is read'; continue }
            foreach ($q in @($p.Value.PSObject.Properties)) {
                if ($OwnAutoLists -ccontains $q.Name) {
                    if ($null -eq $q.Value -or $q.Value -is [string] -or $q.Value -isnot [System.Array]) { $left += ('autoMode.{0}: not a list; none of it is read' -f $q.Name); continue }
                    foreach ($e in @($q.Value)) {
                        if ($e -is [string]) { $auto[$q.Name] += $e }
                        else { $left += ('autoMode.{0}: {1}: not a text; left out' -f $q.Name, (Get-OwnShort (ConvertTo-Json -InputObject $e -Compress -Depth 10))) }
                    }
                }
                else { $left += ('autoMode.{0}: the own file holds only allow, soft_deny and hard_deny of the auto mode; left out' -f $q.Name) }
            }
        }
        else { $left += ('{0}: a key the own file does not hold (it holds permissions allow, ask, deny, autoMode allow, soft_deny, hard_deny and env); left out' -f $p.Name) }
    }
    return @{ rules = $rules; auto = $auto; env = $values; left = $left }
}

# A text of the owner's written as the lists' are: the placeholders, a shell text's word quoted when its folder holds a space.
function Expand-OwnText([string] $Text, [string] $Repo, [string] $Skills) {
    return (Expand-ListsLine $Text $Repo $Skills -Shell:($Text -match '^(Bash\(|PowerShell\(|powershell )'))
}

# --- the text, edited in place -----------------------------------------------------------------------------
# A JSON string literal, every control character escaped.
function Get-OwnLiteral([string] $s) {
    $b = New-Object System.Text.StringBuilder
    [void] $b.Append('"')
    foreach ($ch in $s.ToCharArray()) {
        $n = [int] $ch
        if ($ch -eq '"') { [void] $b.Append('\"') }
        elseif ($ch -eq '\') { [void] $b.Append('\\') }
        elseif ($n -eq 10) { [void] $b.Append('\n') }
        elseif ($n -eq 13) { [void] $b.Append('\r') }
        elseif ($n -eq 9) { [void] $b.Append('\t') }
        elseif ($n -lt 32) { [void] $b.Append(('\u{0:x4}' -f $n)) }
        else { [void] $b.Append($ch) }
    }
    [void] $b.Append('"')
    return $b.ToString()
}
function Skip-OwnSpace([string] $J, [int] $i) {
    while ($i -lt $J.Length -and [char]::IsWhiteSpace($J[$i])) { $i++ }
    return $i
}
function Get-OwnTrimEnd([string] $J, [int] $At) {
    while ($At -gt 0 -and [char]::IsWhiteSpace($J[$At - 1])) { $At-- }
    return $At
}
# Where the value starting at $i ends (the end excluded).
function Get-OwnValueEnd([string] $J, [int] $i) {
    $c = [string] $J[$i]
    if ($c -eq '"') {
        $m = $OwnJsonString.Match($J, $i)
        if (-not $m.Success) { throw 'an unclosed string' }
        return $i + $m.Length
    }
    if ($c -eq '{' -or $c -eq '[') {
        $depth = 0
        while ($i -lt $J.Length) {
            $c = [string] $J[$i]
            if ($c -eq '"') {
                $m = $OwnJsonString.Match($J, $i)
                if (-not $m.Success) { throw 'an unclosed string' }
                $i += $m.Length
                continue
            }
            if ($c -eq '{' -or $c -eq '[') { $depth++ }
            elseif ($c -eq '}' -or $c -eq ']') { $depth--; if ($depth -eq 0) { return $i + 1 } }
            $i++
        }
        throw 'an unclosed object'
    }
    while ($i -lt $J.Length -and (',}]').IndexOf([string] $J[$i]) -lt 0 -and -not [char]::IsWhiteSpace($J[$i])) { $i++ }
    return $i
}
# The members of the object whose `{` is at $Open: name, where the name starts, where the value starts and ends.
function Get-OwnMembers([string] $J, [int] $Open) {
    $list = New-Object System.Collections.ArrayList
    $i = Skip-OwnSpace $J ($Open + 1)
    while ($i -lt $J.Length -and [string] $J[$i] -ne '}') {
        $m = $OwnJsonString.Match($J, $i)
        if (-not $m.Success) { throw 'a member''s name expected' }
        $name = ConvertFrom-JsonLiteral $m.Value
        $i = Skip-OwnSpace $J ($i + $m.Length)
        if ([string] $J[$i] -ne ':') { throw 'a colon expected' }
        $vs = Skip-OwnSpace $J ($i + 1)
        $ve = Get-OwnValueEnd $J $vs
        [void] $list.Add(@{ name = $name; start = $m.Index; value = $vs; end = $ve })
        $i = Skip-OwnSpace $J $ve
        if ([string] $J[$i] -eq ',') { $i = Skip-OwnSpace $J ($i + 1) }
    }
    return , $list
}
function Find-OwnMember($Members, [string] $Name) { foreach ($m in $Members) { if ($m.name -ceq $Name) { return $m } }; return $null }
function Get-OwnNewline([string] $J) { if ($J.Contains("`r`n")) { return "`r`n" } else { return "`n" } }
# The spaces that open the line holding $At.
function Get-OwnIndent([string] $J, [int] $At) {
    $ls = if ($At -gt 0) { $J.LastIndexOf("`n", $At - 1) } else { -1 }
    $i = $ls + 1
    $k = $i
    while ($k -lt $J.Length -and ([string] $J[$k] -eq ' ' -or [string] $J[$k] -eq "`t")) { $k++ }
    return $J.Substring($i, $k - $i)
}
# Texts (each already a JSON value) added after the last of a container ([ or { at $Open), one a line when the
# container holds one a line, else after a comma and a space; an empty container opened on lines of its own.
function Add-OwnAfterLast([string] $J, [int] $Open, [string[]] $Values) {
    $close = (Get-OwnValueEnd $J $Open) - 1
    $first = Skip-OwnSpace $J ($Open + 1)
    $nl = Get-OwnNewline $J
    $ind = Get-OwnIndent $J $Open
    if ($first -ge $close) {
        $inner = $nl + ((@($Values | ForEach-Object { $ind + '  ' + $_ })) -join (',' + $nl)) + $nl + $ind
        return $J.Substring(0, $Open + 1) + $inner + $J.Substring($close)
    }
    $lineBreak = $J.IndexOf("`n", $Open)
    if ($lineBreak -ge 0 -and $lineBreak -lt $first) { $sep = ',' + $nl + (Get-OwnIndent $J $first) } else { $sep = ', ' }
    $at = Get-OwnTrimEnd $J $close
    return $J.Substring(0, $at) + ((@($Values | ForEach-Object { $sep + $_ })) -join '') + $J.Substring($at)
}
# The `{` or `[` of the container at a path of names from the root object, each missing member made.
function Get-OwnContainer([string] $J, [string[]] $Path, [string] $Last) {
    $open = Skip-OwnSpace $J 0
    if ([string] $J[$open] -ne '{') { throw 'the file is not a JSON object' }
    for ($k = 0; $k -lt $Path.Count; $k++) {
        $want = if ($k -eq $Path.Count - 1) { $Last } else { '{' }
        $m = Find-OwnMember (Get-OwnMembers $J $open) $Path[$k]
        if (-not $m) {
            $empty = if ($want -eq '[') { '[]' } else { '{}' }
            $J = Add-OwnAfterLast $J $open @((Get-OwnLiteral $Path[$k]) + ': ' + $empty)
            $m = Find-OwnMember (Get-OwnMembers $J $open) $Path[$k]
        }
        if ([string] $J[$m.value] -ne $want) { throw ('{0} is not a{1}' -f $Path[$k], $(if ($want -eq '[') { ' list' } else { 'n object' })) }
        $open = $m.value
    }
    return @{ text = $J; open = $open }
}

# --- the merge ---------------------------------------------------------------------------------------------
function Merge-OwnSettings([string] $Text, $Entries, [string] $Repo, [string] $Skills) {
    $obj = $Text | ConvertFrom-Json
    $added = @()
    $carried = @()
    $left = @($Entries.left)
    $out = $Text
    foreach ($list in $OwnLists) {
        $have = @()
        if ($obj.permissions -and $obj.permissions.PSObject.Properties[$list]) { $have = @($obj.permissions.$list | Where-Object { $null -ne $_ } | ForEach-Object { [string] $_ }) }
        $add = @()
        foreach ($r in @($Entries.rules[$list])) {
            $x = Expand-OwnText $r $Repo $Skills
            if ($have -ccontains $x) { $left += ('{0}: {1}: the lists hold it already' -f $list, (Get-OwnShort $x)); continue }
            if ($add -ccontains $x) { $left += ('{0}: {1}: twice in the own file, carried once' -f $list, (Get-OwnShort $x)); continue }
            $add += $x
        }
        if (-not $add.Count) { continue }
        $c = Get-OwnContainer $out @('permissions', $list) '['
        $out = Add-OwnAfterLast $c.text $c.open @($add | ForEach-Object { Get-OwnLiteral $_ })
        foreach ($x in $add) { $added += @{ list = $list; text = $x }; $carried += ('{0}: {1}' -f $list, $x) }
    }
    # His sentences for the auto mode, after the lists' own, one never twice; a carried line holds the sentence cut
    # at eighty characters.
    foreach ($list in $OwnAutoLists) {
        $name = 'autoMode.' + $list
        $have = @()
        if ($obj.autoMode -and $obj.autoMode.PSObject.Properties[$list]) { $have = @($obj.autoMode.$list | Where-Object { $null -ne $_ } | ForEach-Object { [string] $_ }) }
        $add = @()
        foreach ($r in @($Entries.auto[$list])) {
            $x = Expand-OwnText $r $Repo $Skills
            if ($have -ccontains $x) { $left += ('{0}: {1}: the lists hold it already' -f $name, (Get-OwnShort $x)); continue }
            if ($add -ccontains $x) { $left += ('{0}: {1}: twice in the own file, carried once' -f $name, (Get-OwnShort $x)); continue }
            $add += $x
        }
        if (-not $add.Count) { continue }
        $c = Get-OwnContainer $out @('autoMode', $list) '['
        $out = Add-OwnAfterLast $c.text $c.open @($add | ForEach-Object { Get-OwnLiteral $_ })
        foreach ($x in $add) { $added += @{ list = $name; text = $x }; $carried += ('{0}: {1}' -f $name, (Get-OwnShort $x)) }
    }
    $envHave = @()
    if ($obj.env -is [System.Management.Automation.PSCustomObject]) { $envHave = @($obj.env.PSObject.Properties | ForEach-Object { $_.Name }) }
    $seen = @()
    foreach ($e in @($Entries.env)) {
        $x = Expand-OwnText $e.value $Repo $Skills
        if ($seen -contains $e.name) { continue }
        $seen += $e.name
        if ($envHave -ccontains $e.name) {
            if ($OwnEnvNames -cnotcontains $e.name) { $left += ('env.{0}: a name the lists set; the lists'' value is kept' -f $e.name); continue }
            $c = Get-OwnContainer $out @('env') '{'
            $m = Find-OwnMember (Get-OwnMembers $c.text $c.open) $e.name
            $out = $c.text.Substring(0, $m.value) + (Get-OwnLiteral $x) + $c.text.Substring($m.end)
        }
        else {
            $c = Get-OwnContainer $out @('env') '{'
            $out = Add-OwnAfterLast $c.text $c.open @((Get-OwnLiteral $e.name) + ': ' + (Get-OwnLiteral $x))
        }
        $carried += ('env: {0} = {1}' -f $e.name, $x)
    }
    return @{ text = $out; added = $added; carried = $carried; left = $left }
}

# --- the own file written: rules and env values added after what it holds ----------------------------------
function Add-OwnEntries([string] $Text, $Rules, $Values) {
    $nl = "`r`n"
    $out = if ($Text -and $Text.Trim()) { $Text.TrimStart([char] 0xFEFF) } else { '{' + $nl + '  "permissions": {' + $nl + '    "allow": [],' + $nl + '    "ask": [],' + $nl + '    "deny": []' + $nl + '  },' + $nl + '  "env": {}' + $nl + '}' + $nl }
    foreach ($list in $OwnLists) {
        $items = @(@($Rules) | Where-Object { $_ -and $_.list -eq $list } | ForEach-Object { Get-OwnLiteral $_.text })
        if (-not $items.Count) { continue }
        $c = Get-OwnContainer $out @('permissions', $list) '['
        $out = Add-OwnAfterLast $c.text $c.open $items
    }
    foreach ($e in @(@($Values) | Where-Object { $_ })) {
        $c = Get-OwnContainer $out @('env') '{'
        $out = Add-OwnAfterLast $c.text $c.open @((Get-OwnLiteral $e.name) + ': ' + (Get-OwnLiteral $e.value))
    }
    foreach ($list in $OwnAutoLists) {
        $items = @(@($Rules) | Where-Object { $_ -and $_.list -eq ('autoMode.' + $list) } | ForEach-Object { Get-OwnLiteral $_.text })
        if (-not $items.Count) { continue }
        $c = Get-OwnContainer $out @('autoMode', $list) '['
        $out = Add-OwnAfterLast $c.text $c.open $items
    }
    return $out
}
