# Zemen Nova Logo - Usage Guide

This guide describes the recommended usage for the Zemen Nova logo assets included in the repository.

Files

- `assets/images/zemen_nova_logo.svg` - primary scalable wordmark (vector)
- `assets/images/zemen_nova_logo_mono.svg` - monochrome variant for print/emboss
- `assets/images/zemen_nova_logo_dark.svg` - optimized for dark backgrounds

Principles

- Keep clear space equal to the x-height of the wordmark on all sides.
- Minimum display width: 120px for the full wordmark; use emblem-only if smaller.
- Use monochrome for single-color printing and dark variant on dark backgrounds.

Examples

- App bar / header: use `zemen_nova_logo.svg` resized to height 28–40px.
- Favicon / app icon: export emblem-only as a square PNG or convert SVG to required sizes.

If you need multiple export sizes or platform-specific icons (Android adaptive icons / iOS app icons), I can generate them automatically.

Exporting PNG fallbacks

I included a simple PowerShell script at `scripts/export-logos.ps1` that exports PNG fallbacks using ImageMagick (`magick`) or Inkscape. To run locally on Windows:

```powershell
# from the repo root
.\scripts\export-logos.ps1
```

The script outputs PNGs to `assets/images/exports/` with names like `zemen_nova_logo-64.png`.
