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
    private var resizeEdge: ResizeEdge = .none
    private var initialMouseLocation: NSPoint = .zero
    private var initialFrame: NSRect = .zero

    private let edgeThreshold: CGFloat = 12

    enum ResizeEdge {
        case none, bottomRight, bottomLeft, topRight, topLeft
        case right, left, top, bottom
    }

    private func hitTestEdge(at point: NSPoint) -> ResizeEdge {
        let nearLeft = point.x < edgeThreshold
        let nearRight = point.x > bounds.width - edgeThreshold
        let nearBottom = point.y < edgeThreshold
        let nearTop = point.y > bounds.height - edgeThreshold

        // Corners first (larger 2x hit area)
        let cornerThreshold = edgeThreshold * 2.5
        let cornerLeft = point.x < cornerThreshold
        let cornerRight = point.x > bounds.width - cornerThreshold
        let cornerBottom = point.y < cornerThreshold
        let cornerTop = point.y > bounds.height - cornerThreshold

        if cornerRight && cornerBottom { return .bottomRight }
        if cornerLeft && cornerBottom { return .bottomLeft }
        if cornerRight && cornerTop { return .topRight }
        if cornerLeft && cornerTop { return .topLeft }

        // Edges
        if nearRight { return .right }
        if nearLeft { return .left }
        if nearBottom { return .bottom }
        if nearTop { return .top }

        return .none
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.clear.setFill()
        bounds.fill()

        let color: NSColor = isDetected ? .systemGreen : .systemBlue
        let inset: CGFloat = 4.0
        let rect = bounds.insetBy(dx: inset, dy: inset)

        // Thin border
        let borderPath = NSBezierPath(rect: rect)
        borderPath.lineWidth = 1.5
        color.withAlphaComponent(0.3).setStroke()
        borderPath.stroke()

        // Corner brackets
        let cornerLength = min(25.0, min(rect.width, rect.height) / 4)
        let lineWidth: CGFloat = 3.0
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

    // MARK: - Mouse Handling

    override func mouseDown(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        initialMouseLocation = NSEvent.mouseLocation
        initialFrame = window?.frame ?? .zero

        resizeEdge = hitTestEdge(at: location)
        if resizeEdge != .none {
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
            var newX = initialFrame.origin.x
            var newY = initialFrame.origin.y
            var newW = initialFrame.width
            var newH = initialFrame.height

            switch resizeEdge {
            case .right:
                newW = max(100, newW + deltaX)
            case .left:
                newW = max(100, newW - deltaX)
                newX = initialFrame.maxX - newW
            case .bottom:
                newH = max(100, newH - deltaY)
                newY = initialFrame.maxY - newH
            case .top:
                newH = max(100, newH + deltaY)
            case .bottomRight:
                newW = max(100, newW + deltaX)
                newH = max(100, newH - deltaY)
                newY = initialFrame.maxY - newH
            case .bottomLeft:
                newW = max(100, newW - deltaX)
                newX = initialFrame.maxX - newW
                newH = max(100, newH - deltaY)
                newY = initialFrame.maxY - newH
            case .topRight:
                newW = max(100, newW + deltaX)
                newH = max(100, newH + deltaY)
            case .topLeft:
                newW = max(100, newW - deltaX)
                newX = initialFrame.maxX - newW
                newH = max(100, newH + deltaY)
            case .none:
                break
            }

            window.setFrame(NSRect(x: newX, y: newY, width: newW, height: newH), display: true)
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
        resizeEdge = .none
    }

    override func resetCursorRects() {
        let e = edgeThreshold
        let c = edgeThreshold * 2.5
        // Corners
        addCursorRect(NSRect(x: bounds.maxX - c, y: 0, width: c, height: c), cursor: .crosshair)
        addCursorRect(NSRect(x: 0, y: 0, width: c, height: c), cursor: .crosshair)
        addCursorRect(NSRect(x: bounds.maxX - c, y: bounds.maxY - c, width: c, height: c), cursor: .crosshair)
        addCursorRect(NSRect(x: 0, y: bounds.maxY - c, width: c, height: c), cursor: .crosshair)
        // Edges
        addCursorRect(NSRect(x: bounds.maxX - e, y: c, width: e, height: bounds.height - 2 * c), cursor: .resizeLeftRight)
        addCursorRect(NSRect(x: 0, y: c, width: e, height: bounds.height - 2 * c), cursor: .resizeLeftRight)
        addCursorRect(NSRect(x: c, y: 0, width: bounds.width - 2 * c, height: e), cursor: .resizeUpDown)
        addCursorRect(NSRect(x: c, y: bounds.maxY - e, width: bounds.width - 2 * c, height: e), cursor: .resizeUpDown)
    }
}
