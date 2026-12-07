#!/bin/bash
set -euo pipefail

project_directory="$(cd "$(dirname "$0")/.." && pwd)"
bundle="$project_directory/dist/MagicIsland.app"

cd "$project_directory"
swift build --configuration release
binaries_directory="$(swift build --configuration release --show-bin-path)"

rm -rf "$bundle"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
cp "$project_directory/Resources/Info.plist" "$bundle/Contents/Info.plist"
cp "$project_directory/Resources/AppIcon.icns" "$bundle/Contents/Resources/AppIcon.icns"
cp "$binaries_directory/MagicIsland" "$bundle/Contents/MacOS/MagicIsland"
cp "$binaries_directory/island" "$bundle/Contents/MacOS/island"
codesign --force --sign - "$bundle/Contents/MacOS/island"
codesign --force --sign - "$bundle"

echo "$bundle"
