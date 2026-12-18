# Muday brand assets

The approved primary identity is the Black & Gold set in the versioned Figma ZIP at assets/Muday Logo — Refined Master (2).zip. The Green & Gold set is retained as an alternate and is not used by default.

## Source of truth

The Figma ZIP is the versioned master. Platform files are extracted from it by tool/prepare_brand_assets.sh; do not hand-edit generated launcher icons.

## Platform mapping

- **Android:** 108dp adaptive foreground, background and monochrome layers are installed into density-qualified drawable resources (mdpi through xxxhdpi). flutter_launcher_icons generates conventional density-specific mipmap/ic_launcher.png fallbacks. Both adaptive launcher XML resources reference the three supplied layers.
- **iOS:** the 1024px Black & Gold export is installed as the universal AppIcon.png.
- **Flutter web:** the supplied 192px/512px PWA icons and favicon exports are installed at the paths referenced by web/manifest.json.
- **Next.js:** app/icon.png, app/apple-icon.png, public favicon files, PWA icon, Open Graph artwork and the gold/ink wordmarks are prepared before next build.
- **Flutter app UI:** AppLogo uses the gold SVG wordmark in dark themes and the ink SVG wordmark in light themes. These transparent variants are derived from the supplied one-colour SVG exports by removing only their solid background rectangle and applying a high-contrast foreground colour.
- **Alternates:** the complete Green & Gold Android, iOS, PWA, favicon, lockup, social, avatar and monochrome exports are retained under assets/images/brand/alternates/green-gold/.

## Regenerate

From the repository root:

    bash tool/prepare_brand_assets.sh
    bash tool/refresh_brand_assets.sh

The Next.js prebuild lifecycle runs the preparation script automatically.
