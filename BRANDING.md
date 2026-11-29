# Muday brand assets

The approved Muday app icon is the black background / gold monogram export from the Figma logo master.

## Source
- `assets/images/app_icon.png` — Figma-exported master icon.
- The same master is used by `flutter_launcher_icons` for Android, iOS, Web, macOS and Windows.
- Android adaptive icon background is black and foreground uses the logo master.
- Native splash screens use the black/gold logo on black.

## Regenerate platform assets
Run from the repository root whenever the source icon or configuration changes:

```bash
bash tool/refresh_brand_assets.sh
```

This runs the configured Flutter icon and splash generators. Commit their generated platform outputs after checking them on devices/simulators.
