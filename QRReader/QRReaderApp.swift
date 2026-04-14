import SwiftUI

@main
struct QRReaderApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup("QR Reader") {
            ContentView()
                .environmentObject(appDelegate.scannerService)
        }
        .defaultSize(width: 340, height: 500)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    let scannerService = ScannerService()
    var viewfinderPanel: ViewfinderPanel!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Position viewfinder near center of screen
        let screenRect = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        let size = NSSize(width: 250, height: 250)
        let origin = NSPoint(
            x: screenRect.midX - size.width / 2 + 200,
            y: screenRect.midY - size.height / 2
        )

        viewfinderPanel = ViewfinderPanel(
            scannerService: scannerService,
            frame: NSRect(origin: origin, size: size)
        )
        viewfinderPanel.orderFront(nil)

        scannerService.configure(
            windowNumber: viewfinderPanel.windowNumber,
            frameProvider: { [weak self] in self?.viewfinderPanel.frame ?? .zero }
        )
        scannerService.checkPermissions()
        scannerService.startScanning()
    }
}
