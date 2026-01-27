#!/bin/bash
set -e

VERSION=${1:-"0.1.0"}
APP_NAME="VibeCaffeine"
BUILD_DIR=".build"
RELEASE_DIR="release"

echo "Building $APP_NAME v$VERSION..."

# Build release
swift build -c release

# Create app bundle
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/release/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/"
cp "Resources/Info.plist" "$APP_BUNDLE/Contents/"

# Update version in Info.plist
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$APP_BUNDLE/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP_BUNDLE/Contents/Info.plist"

# Create release directory
mkdir -p "$RELEASE_DIR"

# Create zip for GitHub release
ZIP_FILE="$RELEASE_DIR/$APP_NAME.app.zip"
rm -f "$ZIP_FILE"
cd "$BUILD_DIR"
zip -r "../$ZIP_FILE" "$APP_NAME.app"
cd ..

# Calculate SHA256
SHA256=$(shasum -a 256 "$ZIP_FILE" | awk '{print $1}')

echo ""
echo "=== Release v$VERSION ==="
echo "App bundle: $APP_BUNDLE"
echo "Zip file: $ZIP_FILE"
echo "SHA256: $SHA256"
echo ""
echo "Next steps:"
echo "1. Create git tag: git tag v$VERSION && git push origin v$VERSION"
echo "2. Create GitHub release and upload: $ZIP_FILE"
echo "3. Update Casks/vibe-caffeine.rb with SHA256: $SHA256"
