<#
.SYNOPSIS
    The repository a script belongs to, found from the script's own folder: dot-sourced, it defines
    Resolve-RealPath, Get-SkillRepo and Get-HookRepo. The same file sits in every skill folder that
    needs it, and in claude-code/hooks/ for the hooks, the plugin and the install.

.DESCRIPTION
    A skill's folder may be reached through a junction (the install's `~/.claude/skills/<name>`, made
    to the repository's `claude-code/skills/<name>`): the folder is first resolved to its real place,
    each junction or link on the way replaced by its target. The repository is then the folder above
    `claude-code/skills/<name>/scripts`, or, with `skills/<name>/scripts` at a folder's root, the folder
    above `skills/`. A folder found must hold `method/`, else none is found.
    A hook's folder is resolved the same way; its repository is the folder above `claude-code/hooks`
    (the plugin's root is `claude-code/`), or, with `hooks/` at a folder's root, the folder above
    `hooks/`, and must hold `method/` and `me/`; else the folder METHOD_REPO names, holding both
    (LORISSE_REPO, the setting's old name, read when METHOD_REPO is absent: Get-MethodRepoSetting);
    else none.

.EXAMPLE
    . (Join-Path $PSScriptRoot 'repo_root.ps1')
    $repo = Get-SkillRepo $PSScriptRoot
    $repo = Get-HookRepo $PSScriptRoot

.NOTES
    Windows PowerShell 5.1. Reads only. The source stays ASCII.
#>

# A path with every junction or link on its way replaced by its target.
function Resolve-RealPath([string] $Path) {
    $p = [IO.Path]::GetFullPath($Path)
    if ($p.Length -gt 3) { $p = $p.TrimEnd('\') }
    for ($hop = 0; $hop -lt 32; $hop++) {
        $changed = $false
        $cur = $p
        while ($cur) {
            $item = Get-Item -LiteralPath $cur -Force -ErrorAction SilentlyContinue
            if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                $target = @($item.Target | Where-Object { $_ })[0]
                if ($target) {
                    $target = $target -replace '^\\\\\?\\', ''
                    if (-not [IO.Path]::IsPathRooted($target)) { $target = Join-Path (Split-Path -Parent $cur) $target }
                    $target = [IO.Path]::GetFullPath($target)
                    if ($target.Length -gt 3) { $target = $target.TrimEnd('\') }
                    $p = $target + $p.Substring($cur.Length)
                    $changed = $true
                    break
                }
            }
            $parent = Split-Path -Parent $cur
            if (-not $parent -or $parent -eq $cur) { break }
            $cur = $parent
        }
        if (-not $changed) { return $p }
    }
    return $p
}

# The repository of a skill's scripts folder, or $null when the folder is in neither layout.
function Get-SkillRepo([string] $ScriptsDir) {
    $real = Resolve-RealPath $ScriptsDir
    $skills = Split-Path -Parent (Split-Path -Parent $real)
    if (-not $skills -or (Split-Path -Leaf $skills) -ne 'skills') { return $null }
    $up = Split-Path -Parent $skills
    if ((Split-Path -Leaf $up) -eq 'claude-code') { $up = Split-Path -Parent $up }
    if (-not $up -or -not (Test-Path -LiteralPath (Join-Path $up 'method') -PathType Container)) { return $null }
    return $up
}

# The folder the machine's setting names: METHOD_REPO, else LORISSE_REPO (its old name), else ''.
function Get-MethodRepoSetting {
    if ($env:METHOD_REPO) { return $env:METHOD_REPO }
    if ($env:LORISSE_REPO) { return $env:LORISSE_REPO }
    return ''
}

# The repository of a hook's folder (claude-code/hooks, the plugin's), else METHOD_REPO's, or $null.
function Test-MethodRepo([string] $Dir) {
    return [bool] ($Dir -and (Test-Path -LiteralPath (Join-Path $Dir 'method') -PathType Container) -and (Test-Path -LiteralPath (Join-Path $Dir 'me') -PathType Container))
}
function Get-HookRepo([string] $HooksDir) {
    $real = Resolve-RealPath $HooksDir
    $up = Split-Path -Parent $real
    if ((Split-Path -Leaf $real) -eq 'hooks' -and $up -and (Split-Path -Leaf $up) -eq 'claude-code') { $up = Split-Path -Parent $up }
    if (Test-MethodRepo $up) { return $up }
    $setting = Get-MethodRepoSetting
    if ($setting) {
        $named = Resolve-RealPath $setting
        if (Test-MethodRepo $named) { return $named }
    }
    return $null
}
