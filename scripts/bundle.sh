#!/bin/bash
# Builds Momo.app into build/ and signs it for this Mac only (ad-hoc).
# --install also copies it to ~/Applications and starts it there, so "Open at login" has a stable path.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release

APP=build/Momo.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Momo "$APP/Contents/MacOS/Momo"
cp Resources/Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x Momo || true
  mkdir -p "$HOME/Applications"
  rm -rf "$HOME/Applications/Momo.app"
  cp -R "$APP" "$HOME/Applications/Momo.app"
  open "$HOME/Applications/Momo.app"
  echo "Installed to ~/Applications/Momo.app"
fi
