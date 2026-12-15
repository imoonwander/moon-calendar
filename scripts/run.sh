#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -d "dist/Moon Calendar.app" ]]; then
  bash scripts/build.sh
fi
open "$PWD/dist/Moon Calendar.app"
