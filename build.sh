#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app='build/Avatar Work Pet.app'
mkdir -p build/module-cache "$app/Contents/MacOS" "$app/Contents/Resources"
export MACOSX_DEPLOYMENT_TARGET=12.0
xcrun swiftc -swift-version 5 -O -module-cache-path build/module-cache Sources/*.swift -o "$app/Contents/MacOS/AvatarWorkPet"
cp Info.plist "$app/Contents/Info.plist"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$app"
printf 'Built %s\n' "$app"
