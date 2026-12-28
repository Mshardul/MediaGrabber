import AppKit
import Foundation
import GrabberKit

@MainActor
extension DownloadsGridController {
    // Spare width goes to Title so the table spans its container; scrolling appears only when columns truly don't fit.
    func canRefreshLiveCells(for state: DownloadsGridSyncState) -> Bool {
        guard state.scrollToRowID == nil else { return false }
        guard !tableView.tableColumns.isEmpty else { return false }
        return visibleColumns == state.visibleColumns
            && columnConfig == state.columnConfig
            && selectedJobIDs == state.selectedJobIDs
            && selectionAnchorID == state.selectionAnchorID
            && visibleChildOrder == state.visibleChildOrder
            && items == state.items
            && paintedRows == RowPaint.paints(of: state.items)
    }

    func refreshLiveColumns() {
        guard tableView.numberOfRows == items.count else {
            tableView.reloadData()
            return
        }
        var columns = IndexSet()
        for (index, column) in tableView.tableColumns.enumerated() {
            guard let columnID = DownloadsGridColumns.columnID(from: column.identifier) else { continue }
            switch columnID {
            case .progress, .speed, .eta, .size:
                columns.insert(index)
            default:
                break
            }
        }
        guard !columns.isEmpty else { return }
        tableView.reloadData(
            forRowIndexes: IndexSet(integersIn: 0 ..< items.count),
            columnIndexes: columns
        )
    }

    @objc
    func viewportDidScroll() {
        tableView.repinAllRows()
    }

    func fillViewportWithTitle() {
        let titleIdentifier = DownloadsGridColumns.identifier(for: .title)
        guard let title = tableView.tableColumn(withIdentifier: titleIdentifier) else { return }
        let base = DownloadsGridColumns.resolvedWidth(for: titleIdentifier, config: columnConfig)
        let others = tableView.tableColumns.filter { $0 !== title }.reduce(CGFloat(0)) { $0 + $1.width }
        let actions = tableView.tableColumn(withIdentifier: DownloadsGridColumns.identifier(for: .actions))
        let target = PinnedColumns.titleWidth(
            wanted: max(base, scrollView.contentSize.width - others),
            viewport: scrollView.contentSize.width,
            otherPinned: DownloadsGridColumns.selectionWidth + (actions?.width ?? 0),
            minimum: ColumnMetrics.minWidth(for: .title)
        )
        guard abs(title.width - target) > 0.5 else { return }
        let wasApplying = applyingColumnWidths
        applyingColumnWidths = true
        title.width = target
        applyingColumnWidths = wasApplying
    }

    @objc
    func viewportDidResize() {
        applyResolvedWidths()
    }

    func tableViewColumnDidResize(_ notification: Notification) {
        guard !applyingColumnWidths else { return }
        guard let column = notification.userInfo?["NSTableColumn"] as? NSTableColumn else { return }
        guard let columnID = DownloadsGridColumns.columnID(from: column.identifier) else { return }
        guard ColumnMetrics.isResizable(columnID) else { return }
        let clamped = ColumnMetrics.clamped(column.width, for: columnID)
        if abs(clamped - column.width) > 0.5 {
            applyingColumnWidths = true
            column.width = clamped
            applyingColumnWidths = false
        }
        onColumnWidthChange?(columnID, clamped)
    }

    @objc
    func handleColumnDidMoveNotification(_ notification: Notification) {
        guard !applyingColumnOrder else { return }
        guard let oldIndex = columnMoveIndex(notification, key: "NSOldColumn"),
              let newIndex = columnMoveIndex(notification, key: "NSNewColumn"),
              oldIndex != newIndex
        else { return }

        guard isValidColumnLayout() else {
            undoColumnMove(from: newIndex, to: oldIndex)
            return
        }

        guard let source = movedColumnID(at: newIndex), source != .actions, source != .title else {
            undoColumnMove(from: newIndex, to: oldIndex)
            return
        }

        guard let destination = reorderDestinationID(after: newIndex) else {
            undoColumnMove(from: newIndex, to: oldIndex)
            return
        }

        onColumnReorder?(source, destination)
    }

    func autoFitColumn(at columnIndex: Int) {
        guard columnIndex >= 0, columnIndex < tableView.tableColumns.count else { return }
        let column = tableView.tableColumns[columnIndex]
        guard let columnID = DownloadsGridColumns.columnID(from: column.identifier) else { return }
        guard ColumnMetrics.isResizable(columnID) else { return }

        let samples = items.compactMap { item -> String? in
            guard case .child = item else { return nil }
            return displayText(for: item, column: columnID)
        }
        let fitted = ColumnMetrics.autoFitWidth(
            sampleStrings: samples,
            min: ColumnMetrics.minWidth(for: columnID),
            font: tokens.cell,
            chrome: ColumnMetrics.cellChrome(
                for: columnID,
                showsThumbnail: visibleColumns.contains(.thumbnail)
            )
        )
        let clamped = ColumnMetrics.clamped(fitted, for: columnID)
        applyingColumnWidths = true
        column.width = clamped
        applyingColumnWidths = false
        onColumnWidthChange?(columnID, clamped)
    }

    private func columnMoveIndex(_ notification: Notification, key: String) -> Int? {
        (notification.userInfo?[key] as? NSNumber)?.intValue
    }

    private func movedColumnID(at index: Int) -> ColumnID? {
        guard index >= 0, index < tableView.tableColumns.count else { return nil }
        return DownloadsGridColumns.columnID(from: tableView.tableColumns[index].identifier)
    }

    private func reorderDestinationID(after newIndex: Int) -> ColumnID? {
        let nextIndex = newIndex + 1
        guard nextIndex < tableView.tableColumns.count else { return nil }
        return DownloadsGridColumns.columnID(from: tableView.tableColumns[nextIndex].identifier)
    }

    private func isValidColumnLayout() -> Bool {
        let columns = tableView.tableColumns
        guard let first = columns.first,
              first.identifier == DownloadsGridColumns.selectionIdentifier
        else { return false }
        guard let last = columns.last,
              DownloadsGridColumns.columnID(from: last.identifier) == .actions
        else { return false }
        // Title stays second, so it can stay pinned.
        return columns.count > 1 && DownloadsGridColumns.columnID(from: columns[1].identifier) == .title
    }

    private func undoColumnMove(from newIndex: Int, to oldIndex: Int) {
        applyingColumnOrder = true
        tableView.moveColumn(newIndex, toColumn: oldIndex)
        applyingColumnOrder = false
    }

    func applyResolvedWidths() {
        applyingColumnWidths = true
        defer { applyingColumnWidths = false }
        let roomy = roomyWidthsFit()
        for column in tableView.tableColumns {
            var width = DownloadsGridColumns.resolvedWidth(
                for: column.identifier,
                config: columnConfig
            )
            if roomy, let roomyWidth = roomyWidth(for: column) {
                width = roomyWidth
            }
            if abs(column.width - width) > 0.5 {
                column.width = width
            }
            if shouldLockMaxWidth(for: column) {
                column.maxWidth = width
            }
        }
        fillViewportWithTitle()
    }

    // Nil for the title, which takes what is left, and for a width the user chose.
    private func roomyWidth(for column: NSTableColumn) -> CGFloat? {
        guard let columnID = DownloadsGridColumns.columnID(from: column.identifier),
              columnID != .title, ColumnMetrics.isResizable(columnID),
              columnConfig.columnWidths[columnID] == nil
        else { return nil }
        return ColumnMetrics.roomyWidth(for: columnID, headerFont: tokens.header)
    }

    private func roomyWidthsFit() -> Bool {
        let needed = tableView.tableColumns.reduce(CGFloat(0)) { total, column in
            total + (roomyWidth(for: column)
                ?? DownloadsGridColumns.resolvedWidth(for: column.identifier, config: columnConfig))
        }
        return needed <= scrollView.contentSize.width
    }

    private func shouldLockMaxWidth(for column: NSTableColumn) -> Bool {
        guard let columnID = DownloadsGridColumns.columnID(from: column.identifier) else {
            return false
        }
        return !ColumnMetrics.isResizable(columnID)
    }
}
