import AppKit

final class GridRowView: NSTableRowView {
    var tokens = DownloadsGridTokens.aurora
    var isGroupHeader = false
    var isKeyboardFocused = false
    var isPressed = false {
        didSet { redrawState() }
    }

    private(set) var isHovered = false {
        didSet { redrawState() }
    }

    private let leadingBackdrop = GridPinnedBackdropView()
    private let trailingBackdrop = GridPinnedBackdropView()

    override var isSelected: Bool {
        didSet { redrawState() }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self
        ))
        // A replaced tracking area sends no exit, so ask where the pointer is now.
        if isHovered, let window {
            isHovered = bounds.contains(convert(window.mouseLocationOutsideOfEventStream, from: nil))
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        isHovered = false
        isPressed = false
    }

    // A screenshot run ignores the pointer, which may be anywhere while the app is behind other windows.
    override func mouseEntered(with _: NSEvent) {
        isHovered = !RunMode.isScreenshotTour
    }

    override func mouseExited(with _: NSEvent) {
        isHovered = false
    }

    override func layout() {
        super.layout()
        (superview as? GridTableView)?.pinCells(in: self)
    }

    // A reloaded cell arrives on top of the pinned ones.
    override func didAddSubview(_ subview: NSView) {
        super.didAddSubview(subview)
        needsLayout = true
    }

    func lift(_ cells: [NSView], backdrops: (leading: NSRect?, trailing: NSRect?)) {
        var top: [NSView] = []
        for (view, frame) in [(leadingBackdrop, backdrops.leading), (trailingBackdrop, backdrops.trailing)] {
            view.isHidden = frame == nil
            view.frame = frame ?? .zero
            view.needsDisplay = true
            top.append(view)
        }
        top += cells
        guard Array(subviews.suffix(top.count)) != top else { return }
        top.forEach { addSubview($0) }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        drawSeparator(in: dirtyRect)
        guard isKeyboardFocused else { return }
        (tokens.iconTheme.kind == .aurora ? tokens.accent2 : tokens.text).setStroke()
        let path = NSBezierPath(rect: bounds.insetBy(dx: 1, dy: 1))
        path.lineWidth = 2
        path.stroke()
    }

    override func drawBackground(in dirtyRect: NSRect) {
        fillBase(dirtyRect)
    }

    override func drawSelection(in dirtyRect: NSRect) {
        guard selectionHighlightStyle != .none else { return }
        fillSelectionTint(dirtyRect)
    }

    override func drawSeparator(in _: NSRect) {
        let color = isGroupHeader ? tokens.stroke : tokens.hair
        color.setStroke()
        let path = NSBezierPath()
        let lineY = bounds.minY + tokens.hairlineWidth / 2
        path.move(to: NSPoint(x: bounds.minX, y: lineY))
        path.line(to: NSPoint(x: bounds.maxX, y: lineY))
        path.lineWidth = tokens.hairlineWidth
        path.stroke()
    }

    func fillBase(_ rect: NSRect) {
        let fill = isGroupHeader
            ? tokens.accent2.withAlphaComponent(0.10)
            : tokens.ground
        fill.setFill()
        rect.fill()
        fillStateWash(rect)
    }

    func fillStateWash(_ rect: NSRect) {
        let state = InteractionState(hovered: isHovered, pressed: isPressed)
        let wash = InteractionLook.resolve(tokens.iconTheme.kind, .listRow, state).washOpacity
        guard wash > 0 else { return }
        tokens.text.withAlphaComponent(wash).setFill()
        rect.fill(using: .sourceOver)
    }

    private func redrawState() {
        needsDisplay = true
        leadingBackdrop.needsDisplay = true
        trailingBackdrop.needsDisplay = true
    }

    func fillSelectionTint(_ rect: NSRect) {
        tokens.accent2.withAlphaComponent(0.10).setFill()
        rect.fill(using: .sourceOver)
    }
}

// Hides the scrolling cells behind a pinned one, painted as the row is.
final class GridPinnedBackdropView: NSView {
    override func draw(_: NSRect) {
        guard let row = superview as? GridRowView else { return }
        row.tokens.ground.setFill()
        bounds.fill()
        if row.isGroupHeader {
            row.tokens.accent2.withAlphaComponent(0.10).setFill()
            bounds.fill(using: .sourceOver)
        }
        row.fillStateWash(bounds)
        if row.isSelected {
            row.fillSelectionTint(bounds)
        }
    }
}
