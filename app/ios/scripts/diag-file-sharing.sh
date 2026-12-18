#!/usr/bin/env bash
# T40.1 D11 (docs/specs/T40.1.md §3.7): adds UIFileSharingEnabled and LSSupportsOpeningDocumentsInPlace to the Info.plist
# of a built NAPSTOP_DIAG app, so the diagnostics journal (T17 §5.13) shows in the Files app and in Apple Devices on
# Windows. The source Info.plist no longer has them: release builds (TestFlight, T40) never share files. Same pattern as
# diag-always-key.sh. macOS only (plutil); the app is unsigned (xtool signs it).
#   bash ios/scripts/diag-file-sharing.sh build/ios/iphoneos/Runner.app
set -euo pipefail

app="${1:?usage: diag-file-sharing.sh <Runner.app>}"
plist="$app/Info.plist"

[ -f "$plist" ] || { echo "error: $plist not found" >&2; exit 1; }
for key in UIFileSharingEnabled LSSupportsOpeningDocumentsInPlace; do
  if plutil -extract "$key" raw "$plist" >/dev/null 2>&1; then
    echo "- $key: already present"
    continue
  fi
  plutil -insert "$key" -bool true "$plist"
  [ "$(plutil -extract "$key" raw "$plist")" = true ] || { echo "error: $key not set" >&2; exit 1; }
  echo "- $key: added (diag build only, T40.1)"
done
plutil -lint "$plist"
