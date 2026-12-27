import AppKit

final class GridRowView: NSTableRowView {
    var tokens = DownloadsGridTokens.aurora
    var isGroupHeader = false
    var isKeyboardFocused = false

    private let leadingBackdrop = GridPinnedBackdropView()
    private let trailingBackdrop = GridPinnedBackdropView()

    override var isSelected: Bool {
        didSet {
            leadingBackdrop.needsDisplay = true
            trailingBackdrop.needsDisplay = true
        }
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
        tokens.accent.setStroke()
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
        if row.isSelected {
            row.fillSelectionTint(bounds)
        }
    }
}
