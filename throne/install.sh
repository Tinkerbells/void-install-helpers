#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOWNLOAD_DIR="$HOME/downloads/throne"
BINPKGS_DIR="$DOWNLOAD_DIR/binpkgs"

echo "Throne Installer for Void Linux"
echo "==============================="

# Check if xdeb is installed
if ! command -v xdeb &>/dev/null; then
  echo "Error: xdeb is not installed. Please install it first:"
  echo "sudo xbps-install -S xdeb"
  exit 1
fi

# Create download directory
mkdir -p "$DOWNLOAD_DIR"
cd "$DOWNLOAD_DIR"

echo "Fetching latest release information..."

# Get latest release info from GitHub API
LATEST_RELEASE=$(curl -s "https://api.github.com/repos/throneproj/Throne/releases/latest")

# Extract version and download URL for debian package
VERSION=$(echo "$LATEST_RELEASE" | grep '"tag_name"' | sed 's/.*"tag_name": "\([^"]*\)".*/\1/')
DEB_URL=$(echo "$LATEST_RELEASE" | grep '"browser_download_url".*debian-x64\.deb"' | sed 's/.*"browser_download_url": "\([^"]*\)".*/\1/')
DEB_FILENAME="Throne-$VERSION-debian-x64.deb"

if [ -z "$VERSION" ] || [ -z "$DEB_URL" ]; then
  echo "Error: Could not fetch release information"
  exit 1
fi

echo "Latest version: $VERSION"
echo "Downloading $DEB_FILENAME..."

# Download the deb package
if [ ! -f "$DEB_FILENAME" ]; then
  curl -L -o "$DEB_FILENAME" "$DEB_URL"
  echo "Downloaded: $DEB_FILENAME"
else
  echo "File already exists: $DEB_FILENAME"
fi

echo "Converting deb package to xbps format using xdeb..."

# Convert using xdeb
xdeb -Sed "$DEB_FILENAME"

# Find the generated xbps package
XBPS_PACKAGE=$(find . -name "Throne-${VERSION}_*.xbps" | head -n 1)

if [ -z "$XBPS_PACKAGE" ]; then
  echo "Error: Could not find generated xbps package"
  exit 1
fi

echo "Generated package: $XBPS_PACKAGE"

# Create binpkgs directory and move package
mkdir -p "$BINPKGS_DIR"
mv "$XBPS_PACKAGE" "$BINPKGS_DIR/"

# Get the final package name
FINAL_PACKAGE=$(basename "$XBPS_PACKAGE")
PACKAGE_NAME=$(echo "$FINAL_PACKAGE" | sed 's/\.xbps$//')

echo "Package moved to: $BINPKGS_DIR/$FINAL_PACKAGE"

echo "Installing Throne using xbps-install..."

# Install the package
sudo xbps-install -R "$BINPKGS_DIR" "$PACKAGE_NAME"

echo "Installing desktop entry..."

# Create applications directory if it doesn't exist
mkdir -p "$HOME/.local/share/applications"

# Copy the desktop file
cp "$SCRIPT_DIR/throne.desktop" "$HOME/.local/share/applications/"

echo ""
echo "Installation completed successfully!"
echo "Throne should now be available in your system and application menu."
echo ""
echo "You can verify the installation by running:"
echo "  throne --version"
