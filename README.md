# QR Reader

A lightweight macOS app for reading QR codes from anything on your screen. Drag a floating viewfinder over any QR code in any app and it decodes it instantly.

![QR Reader scanning a QR code from a chat message](screenshot.png)

## Features

- **Floating viewfinder** - A transparent overlay you position over any QR code on screen
- **Continuous scanning** - Detects QR codes in real-time (~300ms intervals)
- **Results overlay** - Decoded text appears right below the viewfinder with copy/open actions
- **Clipboard scanning** - Paste a screenshot to decode QR codes from images
- **Scan history** - Keeps track of previously scanned codes
- **App-aware** - Viewfinder hides when you switch to another app, reappears when you switch back

Also supports Aztec, Data Matrix, and PDF417 barcodes.

## Requirements

- macOS 13 (Ventura) or later
- Screen Recording permission (macOS will prompt on first launch)

## Install

Requires Xcode Command Line Tools (or Xcode) with the macOS SDK.

```bash
# Clone and build
git clone https://github.com/chriskoelle/qr-reader.git
cd qr-reader
./build.sh
open ".build/QR Reader.app"

# Optional: copy to Applications
cp -r ".build/QR Reader.app" /Applications/

# Optional: package as DMG
./package.sh
```

If you have Xcode installed, you can also open `QRReader.xcodeproj` directly.

> **Note:** The app is ad-hoc signed, so macOS Gatekeeper will block it on first launch. Go to System Settings > Privacy & Security and click **Open Anyway** to allow it.

## Usage

1. Launch the app - the viewfinder and control window appear
2. Drag the viewfinder over a QR code in any app
3. The decoded text appears in the overlay below the viewfinder
4. Click **Copy** or **Open URL** from the overlay or control window
5. **Pause/Scan** button toggles the viewfinder on and off

### Controls

- **Drag** any edge or corner of the viewfinder to move it
- **Resize** from the bottom-right corner handle
- **Pause** hides the viewfinder, **Scan** brings it back
- **Scan Image from Clipboard** decodes QR codes from copied screenshots

## Tech

Pure Swift/SwiftUI + AppKit. No dependencies. Uses:

- `CGWindowListCreateImage` for screen capture
- `VNDetectBarcodesRequest` (Vision framework) for QR detection
- `NSPanel` for the floating viewfinder overlay
