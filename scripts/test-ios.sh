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
if [[ -z "${CALENDAR_IOS_DESTINATION:-}" ]]; then
  DEVICE_ID="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
phones = [d for group in json.load(sys.stdin)["devices"].values() for d in group if d["name"].startswith("iPhone")]
phones.sort(key=lambda d: d["state"] != "Booted")
if not phones: raise SystemExit("No available iPhone Simulator. Install a runtime in Xcode.")
print(phones[0]["udid"])
')"
  CALENDAR_IOS_DESTINATION="platform=iOS Simulator,id=$DEVICE_ID"
fi
xcrun xcodebuild -project iOS/MoonCalendar.xcodeproj -scheme CalendarPhone \
  -configuration Debug -destination "$CALENDAR_IOS_DESTINATION" \
  -derivedDataPath .build/ios-tests CODE_SIGNING_ALLOWED=NO test "$@"
