#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
bash "$ROOT/tool/prepare_brand_assets.sh"
cd "$ROOT"
flutter pub get
dart run flutter_launcher_icons
bash "$ROOT/tool/prepare_brand_assets.sh"
dart run flutter_native_splash:create
