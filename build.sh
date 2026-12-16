#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app='build/Avatar Work Pet.app'
mkdir -p build/module-cache "$app/Contents/MacOS" "$app/Contents/Resources"
export MACOSX_DEPLOYMENT_TARGET=12.0
# One app for both Apple silicon and Intel Macs.
for arch in arm64 x86_64; do
    xcrun swiftc -swift-version 5 -O -target "$arch-apple-macos12.0" -module-cache-path build/module-cache Sources/*.swift -o "build/pet-$arch"
done
xcrun lipo -create build/pet-arm64 build/pet-x86_64 -output "$app/Contents/MacOS/AvatarWorkPet"
cp Info.plist "$app/Contents/Info.plist"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
rm -rf "$app/Contents/Resources/Avatars" "$app/Contents/Resources/Frames" && cp -R Resources/Frames "$app/Contents/Resources/Frames"
codesign --force --sign - "$app"
printf 'Built %s\n' "$app"
if [[ ${1:-} == --zip ]]; then
    rm -f build/Avatar-Work-Pet.zip
    ditto -c -k --keepParent "$app" build/Avatar-Work-Pet.zip
    printf 'Zipped build/Avatar-Work-Pet.zip\n'
fi
