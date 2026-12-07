#!/bin/bash
set -euo pipefail

project_directory="$(cd "$(dirname "$0")/.." && pwd)"
applications_directory="$HOME/Applications"
installed_bundle="$applications_directory/MagicIsland.app"
command_directory="$HOME/.local/bin"

"$project_directory/bin/build.sh" > /dev/null

if pgrep -x MagicIsland > /dev/null; then
    pkill -x MagicIsland
    sleep 0.5
fi

mkdir -p "$applications_directory" "$command_directory"
rm -rf "$installed_bundle"
cp -R "$project_directory/dist/MagicIsland.app" "$installed_bundle"
ln -sf "$installed_bundle/Contents/MacOS/island" "$command_directory/island"
open -g "$installed_bundle"

echo "App:     $installed_bundle"
echo "Command: $command_directory/island"
