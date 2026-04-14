#!/bin/bash
set -euo pipefail

echo "Building QR Reader..."

SDK=$(xcrun --show-sdk-path 2>/dev/null || true)
if [ -z "$SDK" ]; then
    echo "Error: Xcode or Command Line Tools not found."
    echo "Install Xcode from the App Store or run: xcode-select --install"
    exit 1
fi

ARCH=$(uname -m)
BUILD_DIR=".build"
APP_DIR="$BUILD_DIR/QR Reader.app"
CONTENTS="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS/MacOS"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR"

xcrun swiftc \
    -sdk "$SDK" \
    -target "${ARCH}-apple-macosx13.0" \
    -parse-as-library \
    -O \
    -o "$MACOS_DIR/QRReader" \
    QRReader/QRReaderApp.swift \
    QRReader/ContentView.swift \
    QRReader/ViewfinderPanel.swift \
    QRReader/ScannerService.swift \
    QRReader/ResultsOverlayPanel.swift

cat > "$CONTENTS/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleExecutable</key>
	<string>QRReader</string>
	<key>CFBundleIdentifier</key>
	<string>com.qrreader.app</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>QR Reader</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>1.0</string>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>LSMinimumSystemVersion</key>
	<string>13.0</string>
	<key>CFBundleIconFile</key>
	<string>AppIcon</string>
	<key>NSPrincipalClass</key>
	<string>NSApplication</string>
	<key>NSScreenCaptureUsageDescription</key>
	<string>QR Reader needs screen capture access to read QR codes displayed on your screen.</string>
</dict>
</plist>
PLIST

# Copy icon
RESOURCES="$CONTENTS/Resources"
mkdir -p "$RESOURCES"
cp QRReader/AppIcon.icns "$RESOURCES/"

codesign --force --sign - "$APP_DIR"

echo ""
echo "Built successfully: $APP_DIR"
echo "Run with: open \"$APP_DIR\""
