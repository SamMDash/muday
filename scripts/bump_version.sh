#!/usr/bin/env bash
set -e

# bump_version.sh
# Usage:
#   ./scripts/bump_version.sh patch   # 1.0.0+1 -> 1.0.1+2
#   ./scripts/bump_version.sh minor   # 1.0.0+1 -> 1.1.0+2
#   ./scripts/bump_version.sh major   # 1.0.0+1 -> 2.0.0+2
#   ./scripts/bump_version.sh build   # 1.0.0+1 -> 1.0.0+2
#   ./scripts/bump_version.sh 1.2.0+15

PUBSPEC="pubspec.yaml"

if [ ! -f "$PUBSPEC" ]; then
  echo "Error: pubspec.yaml not found."
  exit 1
fi

CURRENT_VERSION=$(grep "^version: " "$PUBSPEC" | sed 's/version: //')
VERSION_NAME=$(echo "$CURRENT_VERSION" | cut -d'+' -f1)
BUILD_NUMBER=$(echo "$CURRENT_VERSION" | cut -d'+' -f2)

MAJOR=$(echo "$VERSION_NAME" | cut -d'.' -f1)
MINOR=$(echo "$VERSION_NAME" | cut -d'.' -f2)
PATCH=$(echo "$VERSION_NAME" | cut -d'.' -f3)

ACTION=${1:-build}

case "$ACTION" in
  major)
    NEW_MAJOR=$((MAJOR + 1))
    NEW_VERSION="${NEW_MAJOR}.0.0+$((BUILD_NUMBER + 1))"
    ;;
  minor)
    NEW_MINOR=$((MINOR + 1))
    NEW_VERSION="${MAJOR}.${NEW_MINOR}.0+$((BUILD_NUMBER + 1))"
    ;;
  patch)
    NEW_PATCH=$((PATCH + 1))
    NEW_VERSION="${MAJOR}.${MINOR}.${NEW_PATCH}+$((BUILD_NUMBER + 1))"
    ;;
  build)
    NEW_VERSION="${VERSION_NAME}+$((BUILD_NUMBER + 1))"
    ;;
  *)
    if [[ "$ACTION" =~ ^[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$ ]]; then
      NEW_VERSION="$ACTION"
    else
      echo "Usage: $0 [major|minor|patch|build|<version>+<build>]"
      exit 1
    fi
    ;;
esac

# Update pubspec.yaml
sed -i "s/^version: .*/version: $NEW_VERSION/" "$PUBSPEC"

echo "Version bumped: $CURRENT_VERSION -> $NEW_VERSION"

