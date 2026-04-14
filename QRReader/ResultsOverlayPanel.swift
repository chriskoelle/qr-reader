import AppKit
import SwiftUI
import Combine

class ResultsOverlayPanel: NSPanel {
    private var cancellables = Set<AnyCancellable>()

    init(scannerService: ScannerService) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 44),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        level = .floating
        hasShadow = true
        isMovableByWindowBackground = false
        collectionBehavior = [.fullScreenAuxiliary]
        isReleasedWhenClosed = false
        animationBehavior = .utilityWindow

        let hostingView = NSHostingView(
            rootView: ResultsOverlayView()
                .environmentObject(scannerService)
        )
        hostingView.autoresizingMask = [.width, .height]
        contentView = hostingView
    }

    func reposition(relativeTo viewfinderFrame: NSRect) {
        let overlayWidth = min(400, max(250, viewfinderFrame.width))
        let x = viewfinderFrame.midX - overlayWidth / 2
        let y = viewfinderFrame.minY - frame.height - 4
        setFrame(
            NSRect(x: x, y: y, width: overlayWidth, height: frame.height),
            display: true
        )
    }
}

struct ResultsOverlayView: View {
    @EnvironmentObject var scanner: ScannerService

    var body: some View {
        HStack(spacing: 8) {
            if let result = scanner.currentResult {
                Image(systemName: "qrcode")
                    .foregroundColor(.green)
                    .font(.caption)

                Text(result.text)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .font(.system(.caption, design: .monospaced))

                Spacer()

                Button(action: { copyToClipboard(result.text) }) {
                    Image(systemName: "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.borderless)

                if let url = URL(string: result.text),
                   let scheme = url.scheme?.lowercased(),
                   ["http", "https"].contains(scheme) {
                    Button(action: { NSWorkspace.shared.open(url) }) {
                        Image(systemName: "safari")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)
                }
            } else {
                Image(systemName: "viewfinder")
                    .foregroundColor(.secondary)
                    .font(.caption)
                Text("Scanning...")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
