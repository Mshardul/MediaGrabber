import AppKit

@MainActor
extension DownloadsGridController {
    func handleRowDoubleClick(row: Int, column: Int, flags: NSEvent.ModifierFlags) {
        guard let id = childJobID(at: row), !isSelectionColumn(column),
              flags.isDisjoint(with: [.command, .shift])
        else { return }
        onOpenRow?(id)
    }

    func handleRowClick(row: Int, column: Int, flags: NSEvent.ModifierFlags) {
        guard let id = childJobID(at: row) else { return }

        if isSelectionColumn(column) || flags.contains(.command) {
            toggleSelection(of: id)
            return
        }

        if flags.contains(.shift) {
            let next = RowSelection.rangeSelecting(
                from: selectionAnchorID,
                to: id,
                visibleChildOrder: visibleChildOrder,
                replacing: selectedJobIDs
            )
            onSetSelectedJobIDs?(next, selectionAnchorID ?? id)
            return
        }

        onSetSelectedJobIDs?([id], id)
    }

    func childJobID(at row: Int) -> UUID? {
        guard row >= 0, row < items.count else { return nil }
        guard case let .child(model) = items[row] else { return nil }
        return model.id
    }

    private func isSelectionColumn(_ column: Int) -> Bool {
        guard column >= 0, column < tableView.tableColumns.count else { return false }
        return tableView.tableColumns[column].identifier
            == DownloadsGridColumns.selectionIdentifier
    }

    func toggleSelection(of id: UUID) {
        let next = RowSelection.toggle(id, in: selectedJobIDs)
        onSetSelectedJobIDs?(next, anchorAfterToggle(id, in: next))
    }

    func anchorAfterToggle(_ id: UUID, in next: Set<UUID>) -> UUID? {
        if next.contains(id) {
            return id
        }
        if let current = selectionAnchorID, next.contains(current) {
            return current
        }
        return next.first
    }
}
