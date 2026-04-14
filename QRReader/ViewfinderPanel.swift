import AppKit
import Combine

class ViewfinderPanel: NSPanel {
    private var cancellables = Set<AnyCancellable>()

    convenience init(scannerService: ScannerService, frame: NSRect) {
        self.init(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        level = .floating
        hasShadow = false
        isMovableByWindowBackground = false
        collectionBehavior = [.fullScreenAuxiliary]
        isReleasedWhenClosed = false
        animationBehavior = .utilityWindow
        title = "QR Viewfinder"

        let viewfinderView = ViewfinderView(
            frame: NSRect(origin: .zero, size: contentRect(forFrameRect: self.frame).size)
        )
        viewfinderView.autoresizingMask = [.width, .height]
        contentView = viewfinderView

        scannerService.$isDetected
            .receive(on: DispatchQueue.main)
            .sink { [weak self] detected in
                (self?.contentView as? ViewfinderView)?.isDetected = detected
            }
            .store(in: &cancellables)
    }
}

// MARK: - Viewfinder Drawing View

class ViewfinderView: NSView {
    var isDetected: Bool = false {
        didSet { needsDisplay = true }
    }

    private var isDragging = false
    private var isResizing = false
    private var initialMouseLocation: NSPoint = .zero
    private var initialFrame: NSRect = .zero

    private let handleSize: CGFloat = 60

    private var resizeHandleRect: NSRect {
        NSRect(
            x: bounds.maxX - handleSize,
            y: bounds.minY,
            width: handleSize,
            height: handleSize
        )
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.clear.setFill()
        bounds.fill()

        // Draw nearly invisible fill in the border region so macOS
        // delivers mouse events (fully transparent pixels are ignored)
        let grabZone: CGFloat = 30
        let outer = NSBezierPath(rect: bounds)
        let inner = NSBezierPath(rect: bounds.insetBy(dx: grabZone, dy: grabZone))
        outer.append(inner)
        outer.windingRule = .evenOdd
        NSColor.black.withAlphaComponent(0.005).setFill()
        outer.fill()

        let color: NSColor = isDetected ? .systemGreen : .systemBlue
        let inset: CGFloat = 4.0
        let rect = bounds.insetBy(dx: inset, dy: inset)

        // Thin border
        let borderPath = NSBezierPath(rect: rect)
        borderPath.lineWidth = 1.5
        color.withAlphaComponent(0.3).setStroke()
        borderPath.stroke()

        // Corner brackets
        let cornerLength = min(30.0, min(rect.width, rect.height) / 3.5)
        let lineWidth: CGFloat = 5.0
        color.setStroke()

        drawCorner(at: NSPoint(x: rect.minX, y: rect.maxY), dx: 1, dy: -1, length: cornerLength, lineWidth: lineWidth)
        drawCorner(at: NSPoint(x: rect.maxX, y: rect.maxY), dx: -1, dy: -1, length: cornerLength, lineWidth: lineWidth)
        drawCorner(at: NSPoint(x: rect.minX, y: rect.minY), dx: 1, dy: 1, length: cornerLength, lineWidth: lineWidth)
        drawCorner(at: NSPoint(x: rect.maxX, y: rect.minY), dx: -1, dy: 1, length: cornerLength, lineWidth: lineWidth)

        // Resize handle (diagonal lines in bottom-right)
        let handle = NSBezierPath()
        handle.lineWidth = 1.5
        color.withAlphaComponent(0.5).setStroke()
        for i in 1...3 {
            let offset = CGFloat(i) * 4.0
            handle.move(to: NSPoint(x: bounds.maxX - inset - offset, y: bounds.minY + inset))
            handle.line(to: NSPoint(x: bounds.maxX - inset, y: bounds.minY + inset + offset))
        }
        handle.stroke()
    }

    private func drawCorner(at point: NSPoint, dx: CGFloat, dy: CGFloat, length: CGFloat, lineWidth: CGFloat) {
        let path = NSBezierPath()
        path.lineWidth = lineWidth
        path.lineCapStyle = .round
        path.move(to: NSPoint(x: point.x, y: point.y + dy * length))
        path.line(to: point)
        path.line(to: NSPoint(x: point.x + dx * length, y: point.y))
        path.stroke()
    }

    // MARK: - Hit Testing

    override func hitTest(_ point: NSPoint) -> NSView? {
        // Make the border region clickable even though it's transparent.
        // The interior passes clicks through to apps below.
        let borderWidth: CGFloat = 30
        let inner = bounds.insetBy(dx: borderWidth, dy: borderWidth)
        if bounds.contains(point) && !inner.contains(point) {
            return self
        }
        return nil
    }

    // MARK: - Mouse Handling

    override func mouseDown(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        initialMouseLocation = NSEvent.mouseLocation
        initialFrame = window?.frame ?? .zero

        if resizeHandleRect.contains(location) {
            isResizing = true
            isDragging = false
        } else {
            isDragging = true
            isResizing = false
        }
    }

    override func mouseDragged(with event: NSEvent) {
        let current = NSEvent.mouseLocation
        let deltaX = current.x - initialMouseLocation.x
        let deltaY = current.y - initialMouseLocation.y

        guard let window = window else { return }

        if isResizing {
            let newWidth = max(100, initialFrame.width + deltaX)
            let newHeight = max(100, initialFrame.height - deltaY)
            window.setFrame(NSRect(
                x: initialFrame.origin.x,
                y: initialFrame.origin.y + deltaY,
                width: newWidth,
                height: newHeight
            ), display: true)
        } else if isDragging {
            window.setFrame(NSRect(
                x: initialFrame.origin.x + deltaX,
                y: initialFrame.origin.y + deltaY,
                width: initialFrame.width,
                height: initialFrame.height
            ), display: true)
        }
    }

    override func mouseUp(with event: NSEvent) {
        isDragging = false
        isResizing = false
    }

    override func resetCursorRects() {
        addCursorRect(resizeHandleRect, cursor: .crosshair)
    }
}
