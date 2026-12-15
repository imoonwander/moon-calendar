#!/usr/bin/env bash
# Run in a logged-in macOS graphical session, separately from headless CI.
set -euo pipefail
cd "$(dirname "$0")/.."
BIN="dist/Moon Calendar.app/Contents/MacOS/Calendar"
if [[ ! -x "$BIN" ]]; then
  echo 'Build the app before running native layout checks.' >&2
  exit 1
fi
"$BIN" --check-layout --layout-date 2026-10-19
"$BIN" --check-layout --layout-date 2026-08-19
"$BIN" --check-layout --layout-date 2026-08-19 --layout-sources
"$BIN" --check-layout --layout-date 2026-08-19 --layout-sources --layout-height 380

# English long names, official break, make-up workday, absent year, and a constrained viewport.
"$BIN" --check-layout --language en --layout-date 2026-09-19
"$BIN" --check-layout --language en --layout-date 2026-02-15
"$BIN" --check-layout --language en --layout-date 2026-10-10
"$BIN" --check-layout --language en --layout-date 2027-08-19 --layout-sources --layout-height 380
"$BIN" --check-languages --layout-date 2026-10-19
