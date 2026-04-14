#!/bin/bash
set -euo pipefail

# Build the app first
./build.sh

APP_NAME="QR Reader"
DMG_NAME="QR-Reader.dmg"
BUILD_DIR=".build"
DMG_TEMP="$BUILD_DIR/dmg_staging"

echo ""
echo "Packaging DMG..."

rm -rf "$DMG_TEMP" "$BUILD_DIR/$DMG_NAME"
mkdir -p "$DMG_TEMP"

# Copy app and create Applications symlink
cp -r "$BUILD_DIR/$APP_NAME.app" "$DMG_TEMP/"
ln -s /Applications "$DMG_TEMP/Applications"

# Create DMG
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$DMG_TEMP" \
    -ov \
    -format UDZO \
    "$BUILD_DIR/$DMG_NAME"

rm -rf "$DMG_TEMP"

echo ""
echo "DMG created: $BUILD_DIR/$DMG_NAME"
echo "Open it and drag QR Reader to Applications to install."
