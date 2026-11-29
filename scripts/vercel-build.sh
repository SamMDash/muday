#!/usr/bin/env bash
set -euo pipefail

# Vercel builds Flutter web as a static site. Flutter is not preinstalled
# in Vercel's standard build image, so install the stable SDK here.
FLUTTER_DIR="${TMPDIR:-/tmp}/flutter-sdk"

if [[ ! -x "$FLUTTER_DIR/bin/flutter" ]]; then
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi

export PATH="$FLUTTER_DIR/bin:$PATH"
flutter config --no-analytics
flutter precache --web
flutter pub get
bash tool/refresh_brand_assets.sh

: "${SUPABASE_URL:?Set SUPABASE_URL in Vercel Project Environment Variables}"
: "${SUPABASE_ANON_KEY:?Set SUPABASE_ANON_KEY in Vercel Project Environment Variables}"
: "${GOOGLE_WEB_CLIENT_ID:?Set GOOGLE_WEB_CLIENT_ID in Vercel Project Environment Variables}"

# Use the explicit configured origin when supplied. Otherwise use Vercel's
# production URL or deployment URL so OAuth redirect configuration is clear.
if [[ -z "${GOOGLE_WEB_ORIGIN:-}" ]]; then
  VERCEL_HOST="${VERCEL_PROJECT_PRODUCTION_URL:-${VERCEL_URL:-}}"
  if [[ -n "$VERCEL_HOST" ]]; then
    export GOOGLE_WEB_ORIGIN="https://$VERCEL_HOST/"
  else
    echo "GOOGLE_WEB_ORIGIN is required when Vercel URL metadata is unavailable." >&2
    exit 1
  fi
fi

flutter build web --release --base-href="/" \
  --dart-define="ENVIRONMENT=production" \
  --dart-define="SUPABASE_URL=$SUPABASE_URL" \
  --dart-define="SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY" \
  --dart-define="GOOGLE_WEB_CLIENT_ID=$GOOGLE_WEB_CLIENT_ID" \
  --dart-define="GOOGLE_WEB_ORIGIN=$GOOGLE_WEB_ORIGIN" \
  --dart-define="CLOUDINARY_CLOUD_NAME=${CLOUDINARY_CLOUD_NAME:-djqujq4oj}" \
  --dart-define="CLOUDINARY_UPLOAD_PRESET=${CLOUDINARY_UPLOAD_PRESET:-zemen_products}" \
  --dart-define="CLOUDINARY_AVATAR_PRESET=${CLOUDINARY_AVATAR_PRESET:-zemen_avatars}"

test -s build/web/index.html
test -s build/web/flutter_bootstrap.js
test -d build/web/assets
