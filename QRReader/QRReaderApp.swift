import SwiftUI
import Combine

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
    var resultsOverlay: ResultsOverlayPanel!
    private var cancellables = Set<AnyCancellable>()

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

        resultsOverlay = ResultsOverlayPanel(scannerService: scannerService)

        scannerService.configure(
            windowNumber: viewfinderPanel.windowNumber,
            frameProvider: { [weak self] in self?.viewfinderPanel.frame ?? .zero }
        )
        scannerService.checkPermissions()
        scannerService.startScanning()

        // Show viewfinder and position overlay
        viewfinderPanel.orderFront(nil)
        resultsOverlay.orderFront(nil)
        updateOverlayPosition()

        // Track viewfinder movement/resize to reposition overlay
        NotificationCenter.default.publisher(for: NSWindow.didMoveNotification, object: viewfinderPanel)
            .merge(with: NotificationCenter.default.publisher(for: NSWindow.didResizeNotification, object: viewfinderPanel))
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.updateOverlayPosition() }
            .store(in: &cancellables)

        // Tie viewfinder + overlay visibility to scanning state
        scannerService.$isScanning
            .receive(on: DispatchQueue.main)
            .sink { [weak self] scanning in
                if scanning {
                    self?.viewfinderPanel.orderFront(nil)
                    self?.resultsOverlay.orderFront(nil)
                    self?.updateOverlayPosition()
                } else {
                    self?.viewfinderPanel.orderOut(nil)
                    self?.resultsOverlay.orderOut(nil)
                }
            }
            .store(in: &cancellables)
    }

    private func updateOverlayPosition() {
        guard let viewfinderFrame = viewfinderPanel?.frame else { return }
        resultsOverlay.reposition(relativeTo: viewfinderFrame)
    }
}
