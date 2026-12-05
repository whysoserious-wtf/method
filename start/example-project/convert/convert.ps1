<#
.SYNOPSIS
    The conversion: one function, Convert-Unit, over one table of units. Dot-source it.

.DESCRIPTION
    Each unit is a factor to its kind's base unit (metre, gram, second); a temperature has its own
    formula. A unit unknown, or two units of different kinds, throws with the reason.

.EXAMPLE
    . ./convert/convert.ps1
    Convert-Unit -Value 12 -From km -To mi
#>

$script:units = [ordered]@{
    'mm' = @{ kind = 'length'; factor = 0.001 }
    'cm' = @{ kind = 'length'; factor = 0.01 }
    'm'  = @{ kind = 'length'; factor = 1.0 }
    'km' = @{ kind = 'length'; factor = 1000.0 }
    'in' = @{ kind = 'length'; factor = 0.0254 }
    'ft' = @{ kind = 'length'; factor = 0.3048 }
    'mi' = @{ kind = 'length'; factor = 1609.344 }
    'g'  = @{ kind = 'mass'; factor = 1.0 }
    'kg' = @{ kind = 'mass'; factor = 1000.0 }
    'lb' = @{ kind = 'mass'; factor = 453.59237 }
    's'  = @{ kind = 'time'; factor = 1.0 }
    'min' = @{ kind = 'time'; factor = 60.0 }
    'h'  = @{ kind = 'time'; factor = 3600.0 }
    'C'  = @{ kind = 'temperature' }
    'F'  = @{ kind = 'temperature' }
    'K'  = @{ kind = 'temperature' }
}

function Get-UnitNames { return @($script:units.Keys) }

function Convert-Unit([double] $Value, [string] $From, [string] $To) {
    if (-not $script:units.Contains($From)) { throw "unknown unit: $From" }
    if (-not $script:units.Contains($To)) { throw "unknown unit: $To" }
    $a = $script:units[$From]; $b = $script:units[$To]
    if ($a.kind -ne $b.kind) { throw ('{0} is a {1}, {2} a {3}: no conversion' -f $From, $a.kind, $To, $b.kind) }
    if ($a.kind -ne 'temperature') { return $Value * $a.factor / $b.factor }
    $k = switch ($From) { 'C' { $Value + 273.15 } 'F' { ($Value - 32) * 5 / 9 + 273.15 } 'K' { $Value } }
    if ($k -lt 0) { throw "below absolute zero: $Value $From" }
    switch ($To) { 'C' { return $k - 273.15 } 'F' { return ($k - 273.15) * 9 / 5 + 32 } 'K' { return $k } }
}
