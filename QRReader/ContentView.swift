import SwiftUI

struct ContentView: View {
    @EnvironmentObject var scanner: ScannerService

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection
            Divider()
            resultSection
            Divider()
            clipboardButton
            historySection
            Spacer(minLength: 0)
        }
        .padding()
        .frame(minWidth: 300, minHeight: 300)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            Image(systemName: scanner.isScanning ? "camera.viewfinder" : "pause.circle")
                .foregroundColor(scanner.isScanning ? .green : .secondary)
            Text(scanner.isScanning ? "Scanning" : "Paused")
                .font(.headline)
            Spacer()
            Button(scanner.isScanning ? "Pause" : "Scan") {
                scanner.toggleScanning()
            }
        }
    }

    // MARK: - Result Display

    @ViewBuilder
    private var resultSection: some View {
        if !scanner.hasScreenCapturePermission {
            permissionWarning
        } else if let result = scanner.currentResult {
            detectedResult(result)
        } else {
            emptyState
        }
    }

    private var permissionWarning: some View {
        GroupBox {
            VStack(spacing: 8) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 32))
                    .foregroundColor(.orange)
                Text("Screen Recording permission required")
                    .font(.headline)
                Text("Go to System Settings > Privacy & Security > Screen Recording and enable QR Reader.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(8)
        }
    }

    private func detectedResult(_ result: ScannerService.ScanResult) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                Text(result.text)
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(spacing: 8) {
                Button(action: { copyToClipboard(result.text) }) {
                    Label("Copy", systemImage: "doc.on.doc")
                }
                if let url = URL(string: result.text),
                   let scheme = url.scheme?.lowercased(),
                   ["http", "https"].contains(scheme) {
                    Button(action: { NSWorkspace.shared.open(url) }) {
                        Label("Open URL", systemImage: "safari")
                    }
                }
                Spacer()
            }
        }
    }

    private var emptyState: some View {
        GroupBox {
            VStack(spacing: 8) {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 40))
                    .foregroundColor(.secondary)
                Text("Position the viewfinder over a QR code")
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(8)
        }
    }

    // MARK: - Clipboard

    private var clipboardButton: some View {
        Button(action: { scanner.scanFromClipboard() }) {
            Label("Scan Image from Clipboard", systemImage: "doc.on.clipboard")
        }
    }

    // MARK: - History

    @ViewBuilder
    private var historySection: some View {
        if !scanner.history.isEmpty {
            HStack {
                Text("History")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Button("Clear") {
                    scanner.clearHistory()
                }
                .font(.caption)
                .buttonStyle(.borderless)
            }

            List {
                ForEach(scanner.history) { item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.text)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text(item.timestamp, style: .time)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button(action: { copyToClipboard(item.text) }) {
                            Image(systemName: "doc.on.doc")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
            .listStyle(.plain)
        }
    }

    // MARK: - Helpers

    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
