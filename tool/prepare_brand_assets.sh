#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARCHIVE="$ROOT/assets/Muday Logo — Refined Master (2).zip"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
[[ -f "$ARCHIVE" ]] || { echo "Brand source archive not found: $ARCHIVE" >&2; exit 1; }
command -v unzip >/dev/null 2>&1 || { echo "unzip is required to prepare Muday brand assets." >&2; exit 1; }
unzip -q "$ARCHIVE" -d "$TMP_DIR"
SRC="$TMP_DIR/Muday "
copy_asset() {
  local source="$1" destination="$2"
  [[ -f "$source" ]] || { echo "Missing required brand export: $source" >&2; exit 1; }
  mkdir -p "$(dirname "$destination")"
  cp "$source" "$destination"
}
copy_asset "$SRC/iOS / Black & gold / 1024-ios-1024.png" "$ROOT/assets/images/app_icon.png"
copy_asset "$SRC/iOS / Black & gold / 1024-ios-1024.png" "$ROOT/ios/Runner/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
copy_asset "$SRC/Android / Black & gold / foreground / 108@4x.png" "$ROOT/assets/images/brand/muday-adaptive-foreground.png"
copy_asset "$SRC/Android / Black & gold / monochrome / 108@4x.png" "$ROOT/assets/images/brand/muday-adaptive-monochrome.png"
copy_asset "$SRC/Android / Black & gold / background / 108@4x.png" "$ROOT/assets/images/brand/muday-adaptive-background.png"

while IFS=: read -r density scale; do
  for layer in foreground background monochrome; do
    copy_asset "$SRC/Android / Black & gold / $layer / 108@$scale.png" \
      "$ROOT/android/app/src/main/res/drawable-$density/muday_adaptive_$layer.png"
  done
done <<'DENSITIES'
mdpi:1x
hdpi:1.5x
xhdpi:2x
xxhdpi:3x
xxxhdpi:4x
DENSITIES

for layer in foreground background monochrome; do
  copy_asset "$SRC/Android / Black & gold / $layer / 108@4x.png" \
    "$ROOT/android/app/src/main/res/drawable-nodpi/muday_adaptive_$layer.png"
done
for icon_xml in ic_launcher.xml ic_launcher_round.xml; do
  cat > "$ROOT/android/app/src/main/res/mipmap-anydpi-v26/$icon_xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Transparent surface lets Samsung apply its glass treatment and
         Android launchers apply themed-icon colors. -->
    <background android:drawable="@android:color/transparent" />
    <foreground android:drawable="@drawable/muday_adaptive_foreground" />
    <monochrome android:drawable="@drawable/muday_adaptive_monochrome" />
</adaptive-icon>
XML
done

copy_asset "$SRC/Web / Black & gold / PWA 192-192.png" "$ROOT/web/icons/Icon-192.png"
copy_asset "$SRC/Web / Black & gold / PWA 512-512.png" "$ROOT/web/icons/Icon-512.png"
copy_asset "$SRC/Favicon / Black & gold / 48-48.png" "$ROOT/web/favicon.png"
copy_asset "$SRC/Favicon / Black & gold / 16-16.png" "$ROOT/web/favicon-16x16.png"
copy_asset "$SRC/Favicon / Black & gold / 32-32.png" "$ROOT/web/favicon-32x32.png"

copy_asset "$SRC/Web / Black & gold / PWA 512-512.png" "$ROOT/apps/web/app/icon.png"
copy_asset "$SRC/Web / Black & gold / Apple touch 180-180.png" "$ROOT/apps/web/app/apple-icon.png"
copy_asset "$SRC/Web / Black & gold / PWA 192-192.png" "$ROOT/apps/web/public/icons/icon-192.png"
copy_asset "$SRC/Web / Black & gold / Apple touch 180-180.png" "$ROOT/apps/web/public/apple-touch-icon.png"
copy_asset "$SRC/Favicon / Black & gold / 16-16.png" "$ROOT/apps/web/public/favicon-16x16.png"
copy_asset "$SRC/Favicon / Black & gold / 32-32.png" "$ROOT/apps/web/public/favicon-32x32.png"
copy_asset "$SRC/Favicon / Black & gold / 48-48.png" "$ROOT/apps/web/public/favicon-48x48.png"

copy_asset "$SRC/Web navigation lockup / Black & gold-web-lockup.png" "$ROOT/assets/images/brand/muday-wordmark-black-gold.png"
copy_asset "$SRC/Web navigation lockup / Black & gold-web-lockup.png" "$ROOT/apps/web/public/brand/muday-wordmark-black-gold.png"
SOCIAL_SHARE="$SRC/Social share / Black & gold / 1200 × 630-social-1200x630.png"
if [[ -f "$SOCIAL_SHARE" ]]; then
  copy_asset "$SOCIAL_SHARE" "$ROOT/apps/web/public/brand/muday-social-share.png"
else
  # This export is optional for app builds. Keep Next.js metadata resolvable
  # with the master wordmark when the ZIP does not contain a social-share PNG.
  echo "Warning: social-share export missing; using the master wordmark fallback." >&2
  cp "$ROOT/apps/web/public/brand/muday-wordmark-black-gold.png" \
    "$ROOT/apps/web/public/brand/muday-social-share.png"
fi
copy_asset "$SRC/Avatar / Black & gold / 320-avatar-320.png" "$ROOT/apps/web/public/brand/muday-avatar.png"
copy_asset "$SRC/One-color / on white / Black & gold-monochrome.png" "$ROOT/assets/images/brand/muday-wordmark-on-white.png"
copy_asset "$SRC/One-color / reversed / Black & gold-monochrome.png" "$ROOT/assets/images/brand/muday-wordmark-reversed.png"
copy_asset "$SRC/One-color / on white / Black & gold-monochrome.svg" "$ROOT/assets/images/brand/muday-wordmark-on-white.svg"
copy_asset "$SRC/One-color / reversed / Black & gold-monochrome.svg" "$ROOT/assets/images/brand/muday-wordmark-reversed.svg"

sed -e '/<rect width="800" height="126" fill="black"\/>/d' \
    -e 's/fill="white"/fill="#E5CE9B"/g' \
    "$SRC/One-color / reversed / Black & gold-monochrome.svg" \
    > "$ROOT/assets/images/brand/muday-wordmark-gold.svg"
cp "$ROOT/assets/images/brand/muday-wordmark-gold.svg" "$ROOT/apps/web/public/brand/muday-wordmark-gold.svg"
sed -e '/<rect width="800" height="126" fill="white"\/>/d' \
    -e 's/fill="black"/fill="#2A1B13"/g' \
    "$SRC/One-color / on white / Black & gold-monochrome.svg" \
    > "$ROOT/assets/images/brand/muday-wordmark-ink.svg"

ALT="$ROOT/assets/images/brand/alternates/green-gold"
copy_asset "$SRC/iOS / Green & gold / 1024-ios-1024.png" "$ALT/app-icon-ios-1024.png"
copy_asset "$SRC/Web / Green & gold / PWA 192-192.png" "$ALT/pwa-192.png"
copy_asset "$SRC/Web / Green & gold / PWA 512-512.png" "$ALT/pwa-512.png"
copy_asset "$SRC/Web / Green & gold / Apple touch 180-180.png" "$ALT/apple-touch-180.png"
copy_asset "$SRC/Favicon / Green & gold / 16-16.png" "$ALT/favicon-16.png"
copy_asset "$SRC/Favicon / Green & gold / 32-32.png" "$ALT/favicon-32.png"
copy_asset "$SRC/Favicon / Green & gold / 48-48.png" "$ALT/favicon-48.png"
copy_asset "$SRC/Web navigation lockup / Green & gold-web-lockup.png" "$ALT/web-lockup.png"
GREEN_SOCIAL_SHARE="$SRC/Social share / Green & gold / 1200 × 630-social-1200x630.png"
if [[ -f "$GREEN_SOCIAL_SHARE" ]]; then
  copy_asset "$GREEN_SOCIAL_SHARE" "$ALT/social-share.png"
else
  echo "Warning: Green & Gold social-share export missing; reusing Black & Gold fallback." >&2
  cp "$ROOT/apps/web/public/brand/muday-social-share.png" "$ALT/social-share.png"
fi
copy_asset "$SRC/Avatar / Green & gold / 320-avatar-320.png" "$ALT/avatar.png"
copy_asset "$SRC/One-color / on white / Green & gold-monochrome.png" "$ALT/monochrome-on-white.png"
copy_asset "$SRC/One-color / reversed / Green & gold-monochrome.png" "$ALT/monochrome-reversed.png"
copy_asset "$SRC/One-color / on white / Green & gold-monochrome.svg" "$ALT/monochrome-on-white.svg"
copy_asset "$SRC/One-color / reversed / Green & gold-monochrome.svg" "$ALT/monochrome-reversed.svg"
for layer in foreground background monochrome; do
  mkdir -p "$ALT/android/$layer"
  for scale in 1x 1.5x 2x 3x 4x; do
    copy_asset "$SRC/Android / Green & gold / $layer / 108@$scale.png" "$ALT/android/$layer/108@$scale.png"
  done
done
echo "Muday Black & Gold assets prepared from the versioned Figma ZIP."
