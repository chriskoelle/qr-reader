# QR Reader

macOS app for reading QR codes from any app via a floating viewfinder overlay.

## Build

```bash
./build.sh          # Build .app bundle to .build/
./package.sh        # Build + create DMG installer
```

Requires Xcode Command Line Tools with macOS SDK. Targets macOS 13+.

Alternatively, open `QRReader.xcodeproj` in Xcode (requires full Xcode install).

## Architecture

Pure Swift, no external dependencies. Four source files:

- `QRReader/QRReaderApp.swift` - App entry point + AppDelegate managing window lifecycle
- `QRReader/ScannerService.swift` - Screen capture (CGWindowListCreateImage) + QR detection (Vision framework). Runs detection on background queue every 300ms.
- `QRReader/ViewfinderPanel.swift` - Floating transparent NSPanel with custom NSView for drawing corner brackets. Invisible border fill for mouse hit testing on transparent areas.
- `QRReader/ContentView.swift` - SwiftUI control window (results, history, clipboard scan)
- `QRReader/ResultsOverlayPanel.swift` - Small NSPanel anchored below viewfinder showing live results

## Key design decisions

- Viewfinder is a borderless `NSPanel` with `.nonactivatingPanel` style so it doesn't steal focus
- Border region uses 0.5% opacity fill so macOS delivers mouse events to transparent areas
- Screen capture uses `CGWindowListCreateImage` with `.optionOnScreenBelowWindow` to exclude the viewfinder itself
- Coordinate conversion: NSScreen (bottom-left origin) to CGImage display coords (top-left origin) using main display height
- Result clearing uses a miss counter (3 consecutive empty scans) rather than explicit clearing
- Viewfinder hides on app deactivation via `NSWorkspace.didActivateApplicationNotification`
