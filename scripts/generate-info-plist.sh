#!/bin/bash
# Generate Info.plist from version file
# Usage: ./scripts/generate-info-plist.sh <output_path>

set -e

OUTPUT_PATH=${1:-.build/VibeCaffeine.app/Contents/Info.plist}
VERSION=$(cat version)

cat > "$OUTPUT_PATH" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Vibe Caffeine</string>
    <key>CFBundleDisplayName</key><string>Vibe Caffeine</string>
    <key>CFBundleIdentifier</key><string>com.jjy.VibeCaffeine</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleExecutable</key><string>VibeCaffeine</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
</dict>
</plist>
EOF
