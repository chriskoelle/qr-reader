import AppKit
import Vision
import Combine

class ScannerService: ObservableObject {
    @Published var isScanning = false
    @Published var isDetected = false
    @Published var currentResult: ScanResult?
    @Published var history: [ScanResult] = []
    @Published var hasScreenCapturePermission = true

    struct ScanResult: Identifiable, Equatable {
        let id = UUID()
        let text: String
        let timestamp: Date

        static func == (lhs: ScanResult, rhs: ScanResult) -> Bool {
            lhs.text == rhs.text
        }
    }

    private var windowNumber: Int = 0
    private var frameProvider: (() -> NSRect)?
    private var timer: Timer?
    private var isProcessing = false
    private var missCount = 0
    private let missThreshold = 3 // Clear result after ~1s of no detection
    private let detectionQueue = DispatchQueue(label: "com.qrreader.detection", qos: .userInitiated)

    func configure(windowNumber: Int, frameProvider: @escaping () -> NSRect) {
        self.windowNumber = windowNumber
        self.frameProvider = frameProvider
    }

    func checkPermissions() {
        hasScreenCapturePermission = CGPreflightScreenCaptureAccess()
        if !hasScreenCapturePermission {
            CGRequestScreenCaptureAccess()
        }
    }

    func startScanning() {
        guard !isScanning else { return }
        isScanning = true
        timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
            self?.performScan()
        }
    }

    func stopScanning() {
        isScanning = false
        isDetected = false
        timer?.invalidate()
        timer = nil
    }

    func toggleScanning() {
        if isScanning { stopScanning() } else { startScanning() }
    }

    func scanFromClipboard() {
        guard let objects = NSPasteboard.general.readObjects(forClasses: [NSImage.self], options: nil),
              let image = objects.first as? NSImage,
              let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return
        }
        detectionQueue.async { [weak self] in
            self?.detectQR(in: cgImage)
        }
    }

    func clearCurrentResult() {
        currentResult = nil
        isDetected = false
    }

    func clearHistory() {
        history.removeAll()
        clearCurrentResult()
    }

    private func performScan() {
        guard !isProcessing else { return }
        guard let frame = frameProvider?() else { return }

        // Use the main display's height for coordinate conversion
        // NSScreen coordinates: origin at bottom-left
        // CGWindowListCreateImage: origin at top-left
        guard let mainScreen = NSScreen.screens.first else { return }
        let screenHeight = mainScreen.frame.height

        let captureRect = CGRect(
            x: frame.origin.x,
            y: screenHeight - frame.origin.y - frame.height,
            width: frame.width,
            height: frame.height
        )

        isProcessing = true

        detectionQueue.async { [weak self] in
            defer { DispatchQueue.main.async { self?.isProcessing = false } }
            guard let self = self else { return }

            guard let image = CGWindowListCreateImage(
                captureRect,
                .optionOnScreenBelowWindow,
                CGWindowID(self.windowNumber),
                .bestResolution
            ) else {
                DispatchQueue.main.async { self.isDetected = false }
                return
            }

            self.detectQR(in: image)
        }
    }

    private func detectQR(in image: CGImage) {
        let request = VNDetectBarcodesRequest { [weak self] request, error in
            guard let results = request.results as? [VNBarcodeObservation] else {
                DispatchQueue.main.async { self?.isDetected = false }
                return
            }

            if let first = results.first, let payload = first.payloadStringValue {
                DispatchQueue.main.async {
                    self?.missCount = 0
                    self?.isDetected = true
                    if self?.currentResult?.text != payload {
                        let result = ScanResult(text: payload, timestamp: Date())
                        self?.currentResult = result
                        // Only add to history and play sound for genuinely new codes
                        if self?.history.first?.text != payload {
                            NSSound(named: "Tink")?.play()
                            self?.history.insert(result, at: 0)
                            if let count = self?.history.count, count > 50 {
                                self?.history = Array(self?.history.prefix(50) ?? [])
                            }
                        }
                    }
                }
            } else {
                DispatchQueue.main.async {
                    self?.isDetected = false
                    self?.missCount += 1
                    if let self = self, self.missCount >= self.missThreshold {
                        self.currentResult = nil
                    }
                }
            }
        }
        request.symbologies = [.qr, .aztec, .dataMatrix, .pdf417]

        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        try? handler.perform([request])
    }
}
