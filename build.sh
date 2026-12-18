#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
test "$(uname -s)" = Darwin || { echo "Build on macOS with Xcode Command Line Tools."; exit 1; }
python3 assets.py
app=build/Lidline.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" build/Lidline.iconset
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" App/Icon.png --out "build/Lidline.iconset/icon_${size}x$size.png" >/dev/null
    big=$((size*2))
    sips -z "$big" "$big" App/Icon.png --out "build/Lidline.iconset/icon_${size}x$size@2x.png" >/dev/null
done
iconutil -c icns build/Lidline.iconset -o "$app/Contents/Resources/Lidline.icns"
cp App/Info.plist "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"
xcrun swiftc -swift-version 5 -O -target arm64-apple-macos13.0 -framework Cocoa -framework WebKit \
  App/main.swift build/Assets.swift -o "$app/Contents/MacOS/Lidline"
codesign --force --sign - "$app"
codesign --verify --strict --verbose "$app"
ditto -c -k --keepParent "$app" build/Lidline-arm64.zip
echo "Built build/Lidline-arm64.zip"
