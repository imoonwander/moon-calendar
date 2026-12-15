#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export CALENDAR_ARCH="${CALENDAR_ARCH:-universal}"
bash scripts/test.sh
bash scripts/build.sh
VERSION="$(tr -d '\n\r' < VERSION)"
ARCHIVE="MoonCalendar-$VERSION-macos-$CALENDAR_ARCH.zip"
ditto -c -k --sequesterRsrc --keepParent "dist/Moon Calendar.app" "dist/$ARCHIVE"
(
  cd dist
  shasum -a 256 "$ARCHIVE" > "$ARCHIVE.sha256"
)
printf 'Packaged dist/%s\n' "$ARCHIVE"
if [[ "${CALENDAR_DMG:-0}" == 1 ]]; then
  IMAGE="MoonCalendar-$VERSION-macos-$CALENDAR_ARCH.dmg"
  mkdir -p .build/moon-dmg-content
  ditto "dist/Moon Calendar.app" ".build/moon-dmg-content/Moon Calendar.app"
  ln -sfn /Applications .build/moon-dmg-content/Applications
  hdiutil create -volname "Moon Calendar" -srcfolder .build/moon-dmg-content -ov -format UDZO "dist/$IMAGE"
  hdiutil verify "dist/$IMAGE"
  (
    cd dist
    shasum -a 256 "$IMAGE" > "$IMAGE.sha256"
  )
  printf 'Packaged dist/%s\n' "$IMAGE"
fi
