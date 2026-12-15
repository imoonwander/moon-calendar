#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -s Resources/hko-2026.json ]]; then
  echo "Missing 2026 calendar data. Follow the import steps in README.md before building or testing." >&2
  exit 1
fi
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app/Contents/Developer ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
python3 scripts/generate-ios-project.py
xcrun xcodebuild -project iOS/MoonCalendar.xcodeproj -scheme CalendarPhone \
  -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath .build/ios CODE_SIGNING_ALLOWED=NO build "$@"
VERSION="$(tr -d '\r\n' < VERSION)"
mkdir -p dist/iOS
ditto .build/ios/Build/Products/Debug-iphonesimulator/CalendarPhone.app dist/iOS/CalendarPhone.app
ditto -c -k --sequesterRsrc --keepParent dist/iOS/CalendarPhone.app "dist/MoonCalendar-$VERSION-ios-simulator.zip"

(
  cd dist
  shasum -a 256 "MoonCalendar-$VERSION-ios-simulator.zip" > "MoonCalendar-$VERSION-ios-simulator.zip.sha256"
)
