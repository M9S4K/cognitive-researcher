#!/bin/bash
# Builds build/Ria.app. macOS only grants audio permissions to a real app bundle,
# so `swift run` on its own is not enough.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release --product Ria
app=build/Ria.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp Support/Info.plist "$app/Contents/Info.plist"
mkdir -p "$app/Contents/Resources"
cp -R Support/Fonts Support/Icons Support/Ria.icns "$app/Contents/Resources/"
cp "$(swift build -c release --show-bin-path)/Ria" "$app/Contents/MacOS/Ria"
codesign --force --sign - "$app"
echo "Built $PWD/$app"
