#!/bin/bash
set -euo pipefail

label="local.magicisland.login"
installed_bundle="$HOME/Applications/MagicIsland.app"
agents_directory="$HOME/Library/LaunchAgents"
agent_file="$agents_directory/$label.plist"
service_domain="gui/$(id -u)"

case "${1:-}" in
on)
    if [ ! -d "$installed_bundle" ]; then
        echo "Magic Island is not installed: run bin/install.sh first" >&2
        exit 1
    fi
    mkdir -p "$agents_directory"
    cat > "$agent_file" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$label</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/open</string>
        <string>-g</string>
        <string>$installed_bundle</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>AssociatedBundleIdentifiers</key>
    <array>
        <string>local.magicisland</string>
    </array>
</dict>
</plist>
PLIST
    launchctl bootout "$service_domain/$label" 2> /dev/null || true
    launchctl bootstrap "$service_domain" "$agent_file"
    echo "Start at login enabled: $agent_file"
    ;;
off)
    launchctl bootout "$service_domain/$label" 2> /dev/null || true
    rm -f "$agent_file"
    echo "Start at login disabled"
    ;;
*)
    echo "Usage: bin/login-item.sh on|off" >&2
    exit 64
    ;;
esac
