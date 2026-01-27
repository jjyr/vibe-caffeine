#!/bin/bash
set -e

# Usage: ./scripts/release-github.sh
# Version is read from the 'version' file

VERSION=$(cat version)
APP_NAME="VibeCaffeine"
RELEASE_DIR="release"
TAG="v$VERSION"

echo "=== GitHub Release $APP_NAME $TAG ==="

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

# Build release using release.sh
./scripts/release.sh

# Get SHA256 from the built zip
ZIP_FILE="$RELEASE_DIR/$APP_NAME.app.zip"
SHA256=$(shasum -a 256 "$ZIP_FILE" | awk '{print $1}')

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
