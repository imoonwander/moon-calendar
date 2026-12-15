#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -s Resources/hko-2026.json ]]; then
  echo "Missing 2026 calendar data. Follow the import steps in README.md before building or testing." >&2
  exit 1
fi
mkdir -p .build/module-cache
xcrun swiftc -module-cache-path .build/module-cache -framework ServiceManagement Sources/CalendarLanguage.swift Sources/CalendarData.swift Sources/LoginItemSettings.swift Tests/main.swift -o .build/calendar-tests
.build/calendar-tests "$PWD/Resources"
