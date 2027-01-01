import AppKit
import GrabberKit

enum GridHeaderHit {
    case sort
    case filter
    case title
}

// AppKit copies cells without retaining Swift reference fields, so stored properties here must stay trivial.
final class GridHeaderCell: NSTableHeaderCell {
    nonisolated(unsafe) static var sharedTokens = DownloadsGridTokens.aurora

    var tokens: DownloadsGridTokens {
        get { Self.sharedTokens }
        set { Self.sharedTokens = newValue }
    }

    var showsSort = false
    var showsFilter = false
    var sortKind: IconKind = .sortNeutral
    var sortActive = false
    var filterActive = false

    static let iconWidth: CGFloat = 14
    // The cell's insets on both sides plus the gap between heading and icons.
    static let padding: CGFloat = 24

    nonisolated static func titleAttributes(font: NSFont) -> [NSAttributedString.Key: Any] {
        [.font: font, .kern: Theme(.aurora).style(.tableHeader).tracking]
    }

    override func draw(withFrame cellFrame: NSRect, in _: NSView) {
        tokens.panelSolid.setFill()
        cellFrame.fill()

        if isSelectionBox {
            GridCheckboxDrawing.draw(in: cellFrame, on: stringValue == "\u{2611}", tokens: tokens)
            drawBottomBorder(in: cellFrame)
            return
        }
        let title = displayTitle as NSString
        let titleAttrs = titleAttributes(color: tokens.dim)
        let titleSize = title.size(withAttributes: titleAttrs)
        let titleRect = NSRect(
            x: cellFrame.minX + 8,
            y: cellFrame.midY - titleSize.height / 2,
            width: min(titleSize.width, cellFrame.width - 16 - iconReserve),
            height: titleSize.height
        )
        title.draw(in: titleRect, withAttributes: titleAttrs)

        var iconX = titleRect.maxX + 4
        if showsSort {
            drawIcon(sortKind, at: NSPoint(x: iconX, y: cellFrame.midY - 6), active: sortActive)
            iconX += Self.iconWidth
        }
        if showsFilter {
            drawIcon(.filter, at: NSPoint(x: iconX, y: cellFrame.midY - 6), active: filterActive)
        }

        drawBottomBorder(in: cellFrame)
    }

    private var isSelectionBox: Bool {
        stringValue == "\u{2610}" || stringValue == "\u{2611}"
    }

    private var displayTitle: String {
        stringValue.uppercased()
    }

    private func titleAttributes(color: NSColor? = nil) -> [NSAttributedString.Key: Any] {
        var attrs = Self.titleAttributes(font: tokens.header)
        if let color {
            attrs[.foregroundColor] = color
        }
        return attrs
    }

    private func drawBottomBorder(in cellFrame: NSRect) {
        tokens.stroke.setStroke()
        let path = NSBezierPath()
        path.move(to: NSPoint(x: cellFrame.minX, y: cellFrame.minY + 0.5))
        path.line(to: NSPoint(x: cellFrame.maxX, y: cellFrame.minY + 0.5))
        path.lineWidth = tokens.hairlineWidth
        path.stroke()
    }

    func hitTest(_ point: NSPoint, in cellFrame: NSRect) -> GridHeaderHit {
        let titleWidth = (displayTitle as NSString).size(withAttributes: titleAttributes()).width
        var iconX = cellFrame.minX + 8 + min(titleWidth, cellFrame.width - 16 - iconReserve) + 4

        if showsSort {
            let sortRect = NSRect(x: iconX, y: cellFrame.minY, width: Self.iconWidth, height: cellFrame.height)
            if sortRect.contains(point) {
                return .sort
            }
            iconX += Self.iconWidth
        }
        if showsFilter {
            let filterRect = NSRect(x: iconX, y: cellFrame.minY, width: Self.iconWidth, height: cellFrame.height)
            if filterRect.contains(point) {
                return .filter
            }
        }
        return .title
    }

    private var iconReserve: CGFloat {
        (showsSort ? Self.iconWidth : 0) + (showsFilter ? Self.iconWidth : 0) + 8
    }

    private func drawIcon(_ kind: IconKind, at origin: NSPoint, active: Bool) {
        let palette = tokens.iconTheme.palette
        IconImage.make(kind, theme: tokens.iconTheme, size: .extraSmall, tint: active ? palette.text : palette.dim)?
            .drawUpright(in: NSRect(origin: origin, size: NSSize(width: 11, height: 11)))
    }
}

extension NSImage {
    // The rect is where the alignment square goes; any margin around it spills outside.
    func drawUpright(in rect: NSRect) {
        let scale = rect.width / alignmentRect.width
        let spill = -alignmentRect.minX * scale
        let rect = rect.insetBy(dx: spill, dy: spill)
        draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
}

final class DownloadsGridHeaderView: NSTableHeaderView {
    var onDoubleClickDivider: ((Int) -> Void)?
    var onHeaderAffordanceClick: ((Int, GridHeaderHit, NSEvent) -> Void)?

    private var readoutView: ColumnWidthReadoutView?
    private var resizingColumnIndex: Int?

    private var table: GridTableView? {
        tableView as? GridTableView
    }

    override func headerRect(ofColumn column: Int) -> NSRect {
        let rect = super.headerRect(ofColumn: column)
        guard let table, column >= 0, column < table.numberOfColumns else { return rect }
        return rect.offsetBy(dx: table.pinnedOffset(column), dy: 0)
    }

    override func column(at point: NSPoint) -> Int {
        table?.pinnedColumn(atX: point.x) ?? super.column(at: point)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let table else { return }
        for column in PinnedColumns.indices(of: table.numberOfColumns) where table.pinnedOffset(column) != 0 {
            table.tableColumns[column].headerCell.draw(withFrame: headerRect(ofColumn: column), in: self)
        }
    }

    // A pinned heading away from its own place takes clicks here; AppKit would act on the column beneath.
    private func handlePinnedClick(at point: NSPoint) -> Bool {
        guard let table, let index = table.pinnedColumn(atX: point.x), table.pinnedOffset(index) != 0 else {
            return false
        }
        let column = table.tableColumns[index]
        if column.identifier == DownloadsGridColumns.selectionIdentifier {
            table.delegate?.tableView?(table, mouseDownInHeaderOf: column)
        }
        return true
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if event.clickCount == 2, let columnIndex = resizeHandleColumnIndex(at: point) {
            onDoubleClickDivider?(columnIndex)
            return
        }

        let columnIndex = column(at: point)
        if let headerCell = headerCell(at: columnIndex) {
            let columnFrame = headerRect(ofColumn: columnIndex)
            let hit = headerCell.hitTest(point, in: columnFrame)
            if hit == .sort || hit == .filter {
                onHeaderAffordanceClick?(columnIndex, hit, event)
                return
            }
        }

        if handlePinnedClick(at: point) {
            return
        }

        if let resizingIndex = resizeHandleColumnIndex(at: point) {
            beginWidthReadout(columnIndex: resizingIndex)
            super.mouseDown(with: event)
            endWidthReadout()
            return
        }

        super.mouseDown(with: event)
    }

    private func beginWidthReadout(columnIndex: Int) {
        guard tableView != nil else { return }
        let view = ColumnWidthReadoutView(frame: .zero)
        addSubview(view)
        readoutView = view
        resizingColumnIndex = columnIndex
        updateWidthReadout(columnIndex: columnIndex)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleLiveResize(_:)),
            name: NSTableView.columnDidResizeNotification,
            object: tableView
        )
    }

    @objc
    private func handleLiveResize(_: Notification) {
        guard let index = resizingColumnIndex else { return }
        updateWidthReadout(columnIndex: index)
    }

    private func updateWidthReadout(columnIndex: Int) {
        guard let tableView, columnIndex < tableView.tableColumns.count else { return }
        let column = tableView.tableColumns[columnIndex]
        let columnHeaderRect = headerRect(ofColumn: columnIndex)
        let point = NSPoint(x: columnHeaderRect.maxX, y: columnHeaderRect.midY)
        readoutView?.update(width: column.width, near: point, tokens: GridHeaderCell.sharedTokens)
    }

    private func endWidthReadout() {
        NotificationCenter.default.removeObserver(
            self,
            name: NSTableView.columnDidResizeNotification,
            object: tableView
        )
        readoutView?.removeFromSuperview()
        readoutView = nil
        resizingColumnIndex = nil
    }

    private func headerCell(at columnIndex: Int) -> GridHeaderCell? {
        guard columnIndex >= 0, let tableView else { return nil }
        guard columnIndex < tableView.tableColumns.count else { return nil }
        return tableView.tableColumns[columnIndex].headerCell as? GridHeaderCell
    }

    private func resizeHandleColumnIndex(at point: NSPoint) -> Int? {
        guard let tableView else { return nil }
        var edgeX: CGFloat = 0
        for (index, column) in tableView.tableColumns.enumerated() {
            edgeX += column.width
            if abs(point.x - edgeX) <= 4 {
                return index
            }
        }
        return nil
    }
}

@MainActor
enum GridCheckboxDrawing {
    static func draw(in rect: NSRect, on: Bool, tokens: DownloadsGridTokens) {
        let box = NSRect(x: rect.midX - 8, y: rect.midY - 8, width: 16, height: 16)
        let path = NSBezierPath(roundedRect: box.insetBy(dx: 0.5, dy: 0.5), xRadius: 4, yRadius: 4)
        if on {
            tokens.accent2.setFill()
            path.fill()
        }
        (on ? tokens.accent2 : tokens.faint).setStroke()
        path.lineWidth = 1
        path.stroke()
        guard on else { return }
        let tick = tokens.iconTheme.palette.panelSolid
        IconImage.make(.check, theme: tokens.iconTheme, size: .check, tint: tick)?
            .drawUpright(in: NSRect(x: box.midX - 6, y: box.midY - 6, width: 12, height: 12))
    }
}

final class GridCheckboxField: NSTextField, GridCell {
    var shown: (content: CellContent, appearance: CellAppearance)?
    var send: ((GridIntent) -> Void)?

    override func draw(_: NSRect) {
        GridCheckboxDrawing.draw(in: bounds, on: stringValue == "\u{2611}", tokens: GridHeaderCell.sharedTokens)
    }

    func draw(_ content: CellContent, tokens _: DownloadsGridTokens) {
        guard case let .checkbox(jobID, selected) = content else { return }
        stringValue = selected ? "☑" : "☐"
        alignment = .center
        setAccessibilityLabel(selected ? "Selected" : "Not selected")
        setAccessibilityRole(.checkBox)
        setAccessibilityCustomActions([
            NSAccessibilityCustomAction(name: selected ? "Deselect" : "Select") { [weak self] in
                self?.send?(.toggleSelection(jobID))
                return true
            }
        ])
        needsDisplay = true
    }
}
