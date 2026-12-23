#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
codesign --verify --strict "dist/Pocket Hardhats.app"
tools="$PWD/.build-package/dmgtools"
mkdir -p .build-package/setup
if [[ ! -d "$tools/dmgbuild" ]]; then
    python3 -m pip install --disable-pip-version-check --no-cache-dir --target "$tools" --only-binary=:all: \
        dmgbuild==1.6.7 ds_store==1.3.3 mac_alias==2.2.3
fi
swiftc -module-cache-path .build-cache/clang Sources/PocketHardhats/Core/Models.swift \
    Sources/PocketHardhats/Art/CrewArt.swift Scripts/InstallerArt.swift -o .build-package/setup/installer-art
.build-package/setup/installer-art .build-package/setup
version="$(plutil -extract CFBundleShortVersionString raw 'dist/Pocket Hardhats.app/Contents/Info.plist')"
output="dist/PocketHardhats-$version.dmg"
PYTHONPATH="$tools" python3 -m dmgbuild -s Scripts/dmg-settings.py "Pocket Hardhats" "$output"
hdiutil verify "$output"
echo "$output"
