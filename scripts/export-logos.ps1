# Export logos to PNG fallbacks
# Usage: Open PowerShell, cd to repo root, run: .\scripts\export-logos.ps1

$svgFiles = @(
    'assets/images/zemen_nova_logo.svg',
    'assets/images/zemen_nova_logo_mono.svg',
    'assets/images/zemen_nova_logo_dark.svg'
)

$sizes = @(32,64,128,256,512)
$outDir = 'assets/images/exports'

if (-not (Test-Path $outDir)) {
    New-Item -ItemType Directory -Path $outDir | Out-Null
}

# Prefer ImageMagick (magick), fallback to inkscape
function Export-WithMagick($svg, $width, $out) {
    $cmd = "magick convert -background none -resize ${width}x ${svg} ${out}"
    Write-Host "Running: $cmd"
    cmd.exe /c $cmd
}

function Export-WithInkscape($svg, $width, $out) {
    $cmd = "inkscape ${svg} --export-type=png --export-width=${width} --export-filename=${out}"
    Write-Host "Running: $cmd"
    cmd.exe /c $cmd
}

# Detect which tool is available
$hasMagick = (Get-Command magick -ErrorAction SilentlyContinue) -ne $null
$hasInkscape = (Get-Command inkscape -ErrorAction SilentlyContinue) -ne $null

if (-not $hasMagick -and -not $hasInkscape) {
    Write-Error "Neither ImageMagick (magick) nor Inkscape is available in PATH. Please install one of them and retry."
    exit 1
}

foreach ($svg in $svgFiles) {
    if (-not (Test-Path $svg)) {
        Write-Warning "SVG file not found: $svg - skipping"
        continue
    }
    foreach ($size in $sizes) {
        $base = [System.IO.Path]::GetFileNameWithoutExtension($svg)
        $out = "$outDir/${base}-${size}.png"
        if ($hasMagick) {
            Export-WithMagick $svg $size $out
        } else {
            Export-WithInkscape $svg $size $out
        }
    }
}

Write-Host "Export complete. Files are in $outDir"
