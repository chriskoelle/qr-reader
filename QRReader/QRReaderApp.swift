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

        // Track viewfinder movement/resize to reposition overlay and clear result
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

        // Hide viewfinder when app loses focus, show when it regains focus
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didActivateApplicationNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                guard let self = self else { return }
                guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
                if app.bundleIdentifier == Bundle.main.bundleIdentifier {
                    // Our app activated - show viewfinder if scanning
                    if self.scannerService.isScanning {
                        self.viewfinderPanel.orderFront(nil)
                        self.resultsOverlay.orderFront(nil)
                        self.updateOverlayPosition()
                    }
                } else {
                    // Another app activated - hide viewfinder
                    self.viewfinderPanel.orderOut(nil)
                    self.resultsOverlay.orderOut(nil)
                }
            }
            .store(in: &cancellables)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    private func updateOverlayPosition() {
        guard let viewfinderFrame = viewfinderPanel?.frame else { return }
        resultsOverlay.reposition(relativeTo: viewfinderFrame)
    }
}
