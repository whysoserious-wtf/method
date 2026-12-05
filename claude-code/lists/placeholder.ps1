<#
.SYNOPSIS
    The lists' placeholders written as the install writes them: dot-sourced, it defines Expand-ListsLine
    (one line of text) and Expand-ListsJson (the whole of claude-code/lists/settings.user.json, its strings only).

.DESCRIPTION
    The sources name no folder of a machine. Two placeholders stand for the two folders the install knows
    when it runs:
      <LORISSE>      the repository the install runs from (the clone, wherever it is)
      <USER_SKILLS>  the user-level skills folder the install makes its junctions in (~/.claude/skills)
    Each is written in the slash style written around it: followed by a backslash, the Windows form with
    backslashes (C:\x\lorisse); right after a slash, that slash included, the Git Bash form (/c/x/lorisse);
    else the Windows form with forward slashes (C:/x/lorisse). In a shell text (a rule `Bash(...)` or
    `PowerShell(...)`, a hook's command, a call of claude-code/lists/everyday_calls.txt), a word holding a placeholder
    whose folder holds a space is put between double quotes, unless a double quote opens it already, so
    the written call is one a shell runs and the rule the text that call is.
    Expand-ListsJson rewrites the JSON string literals that hold a placeholder and leaves every other
    character of the file as it is, so the installed file reads like its source.

.EXAMPLE
    . (Join-Path $PSScriptRoot 'placeholder.ps1')
    $text = Expand-ListsJson ([IO.File]::ReadAllText($source)) 'D:\any folder\my clone' 'C:\Users\me\.claude\skills'

.NOTES
    Windows PowerShell 5.1. Reads and writes nothing. The source stays ASCII.
#>

$ListsPlaceholders = @('<LORISSE>', '<USER_SKILLS>')

# A folder in one of the three styles: 'back' (C:\x), 'bash' (/c/x), else forward (C:/x).
function ConvertTo-FolderStyle([string] $Folder, [string] $Style) {
    $fwd = $Folder.Replace('\', '/').TrimEnd('/')
    if ($Style -eq 'back') { return $fwd.Replace('/', '\') }
    if ($Style -eq 'bash' -and $fwd -match '^([A-Za-z]):(/.*)?$') { return '/' + $Matches[1].ToLowerInvariant() + $Matches[2] }
    return $fwd
}

# One line, the placeholders written; -Shell quotes a word whose folder holds a space.
function Expand-ListsLine([string] $Text, [string] $Repo, [string] $Skills, [switch] $Shell) {
    $values = @{ '<LORISSE>' = $Repo; '<USER_SKILLS>' = $Skills }
    foreach ($token in $ListsPlaceholders) {
        $folder = $values[$token]
        if (-not $folder -or $Text.IndexOf($token) -lt 0) { continue }
        $pattern = '(?<open>")?(?<lead>/)?' + [regex]::Escape($token) + '(?<rest>[^\s"()]*)'
        $out = New-Object System.Text.StringBuilder
        $at = 0
        foreach ($m in [regex]::Matches($Text, $pattern)) {
            [void] $out.Append($Text.Substring($at, $m.Index - $at))
            $rest = $m.Groups['rest'].Value
            $style = 'fwd'
            if ($rest.StartsWith('\')) { $style = 'back' }
            elseif ($m.Groups['lead'].Success) { $style = 'bash' }
            $word = (ConvertTo-FolderStyle $folder $style) + $rest
            if ($style -ne 'bash' -and $m.Groups['lead'].Success) { $word = '/' + $word }
            if ($m.Groups['open'].Success) { [void] $out.Append('"' + $word) }
            elseif ($Shell -and $word.Contains(' ')) { [void] $out.Append('"' + $word + '"') }
            else { [void] $out.Append($word) }
            $at = $m.Index + $m.Length
        }
        [void] $out.Append($Text.Substring($at))
        $Text = $out.ToString()
    }
    return $Text
}

# A JSON string literal's text, decoded, and a string encoded back as one.
function ConvertFrom-JsonLiteral([string] $Literal) { return [string] (@(ConvertFrom-Json ('[' + $Literal + ']'))[0]) }
function ConvertTo-JsonLiteral([string] $s) {
    $s = $s.Replace('\', '\\').Replace('"', '\"').Replace("`t", '\t').Replace("`r", '\r').Replace("`n", '\n')
    return '"' + $s + '"'
}

# The settings file's text with every string holding a placeholder written; a shell text is a string that
# starts with `Bash(`, `PowerShell(` or `powershell ` (a hook's command).
function Expand-ListsJson([string] $Json, [string] $Repo, [string] $Skills) {
    $out = New-Object System.Text.StringBuilder
    $at = 0
    foreach ($m in [regex]::Matches($Json, '"(?:[^"\\]|\\.)*"')) {
        [void] $out.Append($Json.Substring($at, $m.Index - $at))
        $lit = $m.Value
        if (@($ListsPlaceholders | Where-Object { $lit.Contains($_) }).Count) {
            $s = ConvertFrom-JsonLiteral $lit
            $shell = $s -match '^(Bash\(|PowerShell\(|powershell )'
            $lit = ConvertTo-JsonLiteral (Expand-ListsLine $s $Repo $Skills -Shell:$shell)
        }
        [void] $out.Append($lit)
        $at = $m.Index + $m.Length
    }
    [void] $out.Append($Json.Substring($at))
    return $out.ToString()
}
