import AppKit

final class GridTableView: NSTableView {
    var onRowClick: ((Int, Int, NSEvent.ModifierFlags) -> Void)?
    var onRowDoubleClick: ((Int, Int, NSEvent.ModifierFlags) -> Void)?
    var onKeyboardCommand: ((GridKeyboard.Command) -> Void)?
    var onBecameFirstResponder: (() -> Void)?

    override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        if accepted {
            onBecameFirstResponder?()
        }
        return accepted
    }

    override func keyDown(with event: NSEvent) {
        let command = GridKeyboard.command(
            keyCode: event.keyCode,
            shift: event.modifierFlags.contains(.shift)
        )
        guard command != .ignored else {
            super.keyDown(with: event)
            return
        }
        onKeyboardCommand?(command)
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let row = row(at: point)
        let column = column(at: point)
        guard row >= 0 else {
            super.mouseDown(with: event)
            return
        }
        onRowClick?(row, column, event.modifierFlags)
        if event.clickCount == 2 {
            onRowDoubleClick?(row, column, event.modifierFlags)
        }
        let pressedRow = rowView(atRow: row, makeIfNecessary: false) as? GridRowView
        pressedRow?.isPressed = true
        // AppKit starts a row drag only from its own mouse-down handling, which returns on release.
        super.mouseDown(with: event)
        pressedRow?.isPressed = false
    }

    func pinnedOffset(_ column: Int) -> CGFloat {
        PinnedColumns.offset(
            for: column, of: numberOfColumns, columnRect: rect(ofColumn: column), visible: visibleRect
        )
    }

    func pinnedColumn(atX positionX: CGFloat) -> Int? {
        PinnedColumns.indices(of: numberOfColumns).first { column in
            let frame = rect(ofColumn: column).offsetBy(dx: pinnedOffset(column), dy: 0)
            return positionX >= frame.minX && positionX < frame.maxX
        }
    }

    override func column(at point: NSPoint) -> Int {
        pinnedColumn(atX: point.x) ?? super.column(at: point)
    }

    override func frameOfCell(atColumn column: Int, row: Int) -> NSRect {
        let frame = super.frameOfCell(atColumn: column, row: row)
        guard column >= 0, column < numberOfColumns else { return frame }
        return frame.offsetBy(dx: pinnedOffset(column), dy: 0)
    }

    func repinAllRows() {
        enumerateAvailableRowViews { rowView, _ in
            rowView.needsLayout = true
        }
        headerView?.needsDisplay = true
    }

    // Moves the pinned cells into place and lifts them, on a backdrop, above the cells that scroll beneath.
    func pinCells(in rowView: GridRowView) {
        guard row(for: rowView) >= 0, rowView.numberOfColumns == numberOfColumns else { return }
        var cells: [NSView] = []
        for column in PinnedColumns.indices(of: numberOfColumns) {
            guard let cell = rowView.view(atColumn: column) as? NSView else { continue }
            cell.frame.origin.x = rect(ofColumn: column).minX + pinnedOffset(column)
            cells.append(cell)
        }
        rowView.lift(cells, backdrops: backdropFrames(height: rowView.bounds.height))
    }

    private func backdropFrames(height: CGFloat) -> (leading: NSRect?, trailing: NSRect?) {
        guard numberOfColumns > 2 else { return (nil, nil) }
        // Inset so the row's separator and focus outline stay visible.
        func frame(_ first: Int, _ last: Int) -> NSRect? {
            let offset = pinnedOffset(first)
            guard offset != 0 else { return nil }
            let minX = rect(ofColumn: first).minX + offset
            return NSRect(x: minX, y: 2, width: rect(ofColumn: last).maxX + offset - minX, height: height - 4)
        }
        return (frame(0, 1), frame(numberOfColumns - 1, numberOfColumns - 1))
    }
}
