#!/bin/bash
set -e

# Usage: ./scripts/release-github.sh [version]
# Example: ./scripts/release-github.sh 0.1.0

VERSION=${1:-}
APP_NAME="VibeCaffeine"
BUILD_DIR=".build"
RELEASE_DIR="release"

if [ -z "$VERSION" ]; then
    echo "Usage: $0 <version>"
    echo "Example: $0 0.1.0"
    exit 1
fi

TAG="v$VERSION"

echo "=== Building $APP_NAME $TAG ==="

# Check if gh is installed
if ! command -v gh &> /dev/null; then
    echo "Error: GitHub CLI (gh) is not installed"
    echo "Install with: brew install gh"
    exit 1
fi

# Check if authenticated
if ! gh auth status &> /dev/null; then
    echo "Error: Not authenticated with GitHub CLI"
    echo "Run: gh auth login"
    exit 1
fi

# Build release
echo "Building..."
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

# Create release directory and zip
mkdir -p "$RELEASE_DIR"
ZIP_FILE="$RELEASE_DIR/$APP_NAME.app.zip"
rm -f "$ZIP_FILE"

cd "$BUILD_DIR"
zip -r "../$ZIP_FILE" "$APP_NAME.app"
cd ..

# Calculate SHA256
SHA256=$(shasum -a 256 "$ZIP_FILE" | awk '{print $1}')

echo ""
echo "=== Package Ready ==="
echo "Zip: $ZIP_FILE"
echo "SHA256: $SHA256"
echo ""

# Create and push tag if it doesn't exist
if git rev-parse "$TAG" >/dev/null 2>&1; then
    echo "Tag $TAG already exists"
else
    echo "Creating tag $TAG..."
    git tag "$TAG"
    git push origin "$TAG"
fi

# Create GitHub release
echo "Creating GitHub release..."
gh release create "$TAG" "$ZIP_FILE" \
    --title "$APP_NAME $TAG" \
    --notes "## $APP_NAME $TAG

### Installation

\`\`\`bash
brew tap jjyr/tap
brew install --cask vibe-caffeine
\`\`\`

Or download \`VibeCaffeine.app.zip\` and extract to \`/Applications\`.

### SHA256
\`\`\`
$SHA256
\`\`\`"

echo ""
echo "=== Release Complete ==="
echo "https://github.com/jjyr/vibe-caffeine/releases/tag/$TAG"
echo ""
echo "Update homebrew-tap with:"
echo "  cd ~/Workspace/homebrew-tap"
echo "  sed -i '' 's/sha256 \".*\"/sha256 \"$SHA256\"/' Casks/vibe-caffeine.rb"
echo "  sed -i '' 's/version \".*\"/version \"$VERSION\"/' Casks/vibe-caffeine.rb"
echo "  git add . && git commit -m \"Update vibe-caffeine to $VERSION\" && git push"
