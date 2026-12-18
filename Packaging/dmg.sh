#!/bin/bash
# Run after build.sh. Verify the copy a user will actually drag to Applications.
set -euo pipefail
cd "$(dirname "$0")/.."
test "$(uname -s)" = Darwin
app=build/Lidline.app
image=build/Lidline-arm64.dmg
codesign --verify --strict "$app"
tmp=$(mktemp -d)
cleanup() {
    if [ -d "$tmp/mounted/Lidline.app" ]; then
        hdiutil detach "$tmp/mounted" || return
    fi
    rm -rf "$tmp/stage"
    rmdir "$tmp/mounted" "$tmp" 2>/dev/null || true
}
trap cleanup EXIT
mkdir "$tmp/stage" "$tmp/mounted"
ditto "$app" "$tmp/stage/Lidline.app"
ln -s /Applications "$tmp/stage/Applications"
hdiutil create -ov -volname Lidline -srcfolder "$tmp/stage" -fs HFS+ -format UDZO "$image"
hdiutil verify "$image"
hdiutil attach -readonly -nobrowse -mountpoint "$tmp/mounted" "$image"
test "$(readlink "$tmp/mounted/Applications")" = /Applications
codesign --verify --strict --verbose "$tmp/mounted/Lidline.app"
cmp "$app/Contents/MacOS/Lidline" "$tmp/mounted/Lidline.app/Contents/MacOS/Lidline"
hdiutil detach "$tmp/mounted"
