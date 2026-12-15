#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -s Resources/hko-2026.json ]]; then
  echo "Missing 2026 calendar data. Follow the import steps in README.md before building or testing." >&2
  exit 1
fi
VERSION="$(tr -d '\n\r' < VERSION)"
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo 'VERSION must be a semantic version such as 0.0.1' >&2
  exit 1
fi
APP=".build/staging/Moon Calendar.app"
ARCH="${CALENDAR_ARCH:-$(uname -m)}"
case "$ARCH" in
  universal) ARCHITECTURES=(arm64 x86_64) ;;
  arm64|x86_64) ARCHITECTURES=("$ARCH") ;;
  *) echo 'CALENDAR_ARCH must be arm64, x86_64 or universal' >&2; exit 1 ;;
esac
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" .build/module-cache .build/binaries dist
BINARIES=()
for TARGET_ARCH in "${ARCHITECTURES[@]}"; do
  BINARY=".build/binaries/Calendar-$TARGET_ARCH"
  xcrun swiftc -parse-as-library -O -module-cache-path .build/module-cache \
    -target "$TARGET_ARCH-apple-macosx14.0" -framework AppKit -framework SwiftUI -framework ServiceManagement \
    Sources/CalendarLanguage.swift Sources/CalendarData.swift Sources/CalendarTheme.swift Sources/CalendarWindow.swift Sources/LoginItemSettings.swift Sources/CalendarWeather.swift Sources/CalendarPreferences.swift Sources/LifeHourglassDrawing.swift iOS/Shared/MobileCalendar.swift iOS/Shared/LifeTimer.swift iOS/App/LifeHourglassGeometry.swift iOS/App/LifeTimerView.swift iOS/App/WeatherCardView.swift iOS/App/PhoneCardDeck.swift Sources/App.swift -o "$BINARY"
  BINARIES+=("$BINARY")
done
if [[ "$ARCH" == universal ]]; then
  xcrun lipo -create "${BINARIES[@]}" -output "$APP/Contents/MacOS/Calendar"
else
  cp "${BINARIES[0]}" "$APP/Contents/MacOS/Calendar"
fi
cp LICENSE "$APP/Contents/Resources/LICENSE"
cp Resources/*.json "$APP/Contents/Resources/"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
cp assets/icon/Calendar.icns "$APP/Contents/Resources/"
cp assets/icon/MenuBarIconTemplate*.png "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string></array>
<key>CFBundleExecutable</key><string>Calendar</string>
<key>CFBundleIdentifier</key><string>net.moontool.MoonCalendar</string>
<key>CFBundleName</key><string>Moon Calendar</string>
<key>CFBundleDisplayName</key><string>Moon Calendar</string>
<key>CFBundleIconFile</key><string>Calendar.icns</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP"
plutil -lint "$APP/Contents/Info.plist"
codesign --verify --deep --strict "$APP"
ditto "$APP" "dist/Moon Calendar.app"
printf 'Built dist/Moon Calendar.app (%s, %s)\n' "$VERSION" "$ARCH"
