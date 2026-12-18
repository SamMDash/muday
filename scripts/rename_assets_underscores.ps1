<#
Simple script: rename directories under assets/images to use underscores and lowercase.

Behavior:
- Walks the directory tree under `assets/images` (deepest-first).
- For each directory, computes a new name by replacing spaces with underscores
  and converting to lower-case.
- If the new name differs from the existing name, the directory is renamed.

Usage:
# Dry run (shows proposed renames, doesn't modify anything)
.\scripts\rename_assets_underscores.ps1 -WhatIf

# Apply changes
.\scripts\rename_assets_underscores.ps1

Notes:
- This script only renames directories (folders/subfolders). It does not rename files
  or modify Dart code. After renaming, you should update any code references if needed.
#>

param(
    [switch]$WhatIf
)

# Resolve repository root and move there
$root = Resolve-Path (Join-Path $PSScriptRoot "..")
Set-Location $root.Path

$assetsRoot = Join-Path $root.Path 'assets\images'
if (-not (Test-Path $assetsRoot)) {
    Write-Error "Assets folder not found: $assetsRoot"
    exit 1
}

Write-Output "Scanning directories under: $assetsRoot"

# Get directories, deepest first to avoid conflicts
$dirs = Get-ChildItem -Path $assetsRoot -Recurse -Directory -Force | Sort-Object { $_.FullName.Length } -Descending

$changes = @()
foreach ($d in $dirs) {
    $origName = $d.Name
    $newName = ($origName -replace ' ', '_').ToLowerInvariant()
    if ($newName -ne $origName) {
        $parent = Split-Path -Parent $d.FullName
        $target = Join-Path $parent $newName
        $changes += [PSCustomObject]@{
            Old = $d.FullName
            New = $target
        }
    }
}

if ($changes.Count -eq 0) {
    Write-Output "No directory renames needed."
    exit 0
}

Write-Output "Proposed renames ($($changes.Count)):" 
foreach ($c in $changes) { Write-Output "  FROM: $($c.Old)`n  TO:   $($c.New)`n" }

if ($WhatIf) {
    Write-Output "Dry run complete. No changes made."
    exit 0
}

Write-Output "Applying renames..."
foreach ($c in $changes) {
    try {
        if (Test-Path $c.New) {
            Write-Warning "Target already exists, skipping: $($c.New)"
            continue
        }
        Rename-Item -LiteralPath $c.Old -NewName (Split-Path -Leaf $c.New) -ErrorAction Stop
        Write-Output "Renamed: $($c.Old) -> $($c.New)"
    } catch {
        Write-Error "Failed to rename $($c.Old) -> $($c.New) : $_"
    }
}

Write-Output "Done. After renaming, run 'flutter clean' and 'flutter pub get' and update code references as needed."
