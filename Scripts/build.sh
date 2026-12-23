#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist .build-package
scratch="$PWD/.build-package"
if [[ "${1:-}" == "--clean" ]]; then
    scratch="$(mktemp -d "$PWD/.build-package/clean.XXXXXX")"
fi
Scripts/swift-local build --configuration release --scratch-path "$scratch"
app="$PWD/dist/Pocket Hardhats.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$scratch/AppIcon.iconset"
swiftc -swift-version 5 -module-cache-path "$PWD/.build-cache/clang" \
    Sources/PocketHardhats/Core/Models.swift Sources/PocketHardhats/Art/CrewArt.swift Scripts/AppIcon.swift -o "$scratch/make-icon"
"$scratch/make-icon" "$scratch/AppIcon.iconset"
iconutil -c icns "$scratch/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
for lang in en zh-Hans; do
    mkdir -p "$app/Contents/Resources/$lang.lproj"
    cp "Scripts/$lang.lproj/InfoPlist.strings" "$app/Contents/Resources/$lang.lproj/"
done
cp Scripts/Info.plist "$app/Contents/"
install -m 755 "$scratch/release/PocketHardhats" "$app/Contents/MacOS/PocketHardhats"
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict --verbose=2 "$app"
echo "$app"
