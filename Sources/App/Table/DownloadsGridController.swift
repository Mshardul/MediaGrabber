import AppKit
import Foundation
import GrabberKit

struct DownloadsGridSyncState {
    var items: [VisibleItem]
    var visibleColumns: [ColumnID]
    var columnConfig: ColumnConfig
    var selectedJobIDs: Set<UUID>
    var selectionAnchorID: UUID?
    var visibleChildOrder: [UUID]
    var scrollToRowID: UUID?
    var theme: Theme
    var filterValueProvider: ((ColumnID) -> [FilterChoice])?
}

@MainActor
final class DownloadsGridController: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    let scrollView = NSScrollView()
    let tableView = GridTableView()

    var items: [VisibleItem] = []
    var visibleColumns: [ColumnID] = []
    var columnConfig = ColumnConfig.default
    var selectedJobIDs: Set<UUID> = []
    var selectionAnchorID: UUID?
    var visibleChildOrder: [UUID] = []
    var applyingSelection = false
    var applyingColumnWidths = false
    var applyingColumnOrder = false
    var theme = Theme(themeKind: .aurora, paletteKind: .auroraMintIris)
    var tokens = DownloadsGridTokens.aurora
    var filterValueProvider: ((ColumnID) -> [FilterChoice])?

    var onAction: ((UUID, RowAction) -> Void)?
    var onPlaylistGroupAction: ((UUID, PlaylistGroupAction) -> Void)?
    var onTogglePlaylistGroupCollapsed: ((UUID, Bool) -> Void)?
    var onClearScrollTarget: (() -> Void)?
    var onSetSelectedJobIDs: ((Set<UUID>, UUID?) -> Void)?
    var onSelectAllVisible: (() -> Void)?
    var onClearSelection: (() -> Void)?
    var onColumnWidthChange: ((ColumnID, CGFloat) -> Void)?
    var onColumnReorder: ((ColumnID, ColumnID) -> Void)?
    var onCycleSort: ((ColumnID) -> Void)?
    var onToggleFilter: ((ColumnID, String) -> Void)?
    var onRowReorder: ((Int, Int) -> Void)?
    var onOpenRow: ((UUID) -> Void)?

    // Kept by id, so an inserted row does not move focus to another download.
    var keyboardFocusID: VisibleItem.ID?
    var countdownTask: Task<Void, Never>?
    let failurePopover = NSPopover()

    var rootView: NSView {
        scrollView
    }

    var keyboardFocusRow: Int {
        guard let keyboardFocusID else { return -1 }
        return items.firstIndex { $0.id == keyboardFocusID } ?? -1
    }

    var allVisibleChildrenSelected: Bool {
        !visibleChildOrder.isEmpty && Set(visibleChildOrder) == selectedJobIDs
    }

    override init() {
        super.init()
        configureScrollView()
        configureTableView()
        scrollView.contentView.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(viewportDidResize),
            name: NSView.frameDidChangeNotification,
            object: scrollView.contentView
        )
        scrollView.contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(viewportDidScroll),
            name: NSView.boundsDidChangeNotification,
            object: scrollView.contentView
        )
    }

    func sync(_ state: DownloadsGridSyncState) {
        let previousAppearance = appearance
        let previousColumns = visibleColumns
        let previousConfig = columnConfig
        let previousSelection = selectedJobIDs
        let wasAllSelected = allVisibleChildrenSelected
        let previousFocusRow = keyboardFocusRow

        visibleColumns = state.visibleColumns
        columnConfig = state.columnConfig
        selectedJobIDs = state.selectedJobIDs
        selectionAnchorID = state.selectionAnchorID
        visibleChildOrder = state.visibleChildOrder
        theme = state.theme
        tokens = DownloadsGridTokens.make(theme: theme)
        filterValueProvider = state.filterValueProvider

        let reload = tableView.tableColumns.isEmpty || previousColumns != visibleColumns
            || previousAppearance != appearance
        var rowsMoved = true
        var redrawn = IndexSet()
        if reload {
            items = state.items
            rebuildColumns()
            applyResolvedWidths()
            refreshSelectionHeaderTitle()
            tableView.reloadData()
        } else {
            if previousConfig != columnConfig {
                applyResolvedWidths()
                refreshHeaderCells()
            }
            if wasAllSelected != allVisibleChildrenSelected {
                refreshSelectionHeaderTitle()
                tableView.headerView?.needsDisplay = true
            }
            rowsMoved = applyMembership(state.items)
            redrawn = refreshVisibleCells()
        }
        clampKeyboardFocus(previousRow: previousFocusRow)
        if rowsMoved || previousSelection != selectedJobIDs {
            applySelectionHighlight()
        }
        if rowsMoved || redrawn.contains(keyboardFocusRow) {
            refreshKeyboardChrome()
        }
        updateCountdownTimer()
        if let scrollToRowID = state.scrollToRowID {
            scrollToJob(scrollToRowID)
            onClearScrollTarget?()
        }
    }

    private func configureScrollView() {
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false
        scrollView.documentView = tableView
    }

    private func configureTableView() {
        let header = DownloadsGridHeaderView(frame: NSRect(x: 0, y: 0, width: 0, height: 30))
        header.onDoubleClickDivider = { [weak self] columnIndex in
            self?.autoFitColumn(at: columnIndex)
        }
        header.onHeaderAffordanceClick = { [weak self] columnIndex, hit, event in
            self?.handleHeaderAffordance(columnIndex: columnIndex, hit: hit, event: event)
        }
        tableView.headerView = header
        tableView.style = .plain
        tableView.rowHeight = 41
        tableView.intercellSpacing = NSSize(width: 0, height: 0)
        tableView.allowsColumnReordering = true
        tableView.allowsColumnResizing = true
        tableView.allowsMultipleSelection = true
        tableView.allowsEmptySelection = true
        tableView.usesAlternatingRowBackgroundColors = false
        tableView.gridStyleMask = []
        tableView.focusRingType = .none
        tableView.allowsTypeSelect = false
        tableView.selectionHighlightStyle = .regular
        tableView.backgroundColor = .clear
        tableView.dataSource = self
        tableView.delegate = self
        tableView.columnAutoresizingStyle = .sequentialColumnAutoresizingStyle
        configureRowDragging()
        tableView.onRowClick = { [weak self] row, column, flags in
            self?.handleRowClick(row: row, column: column, flags: flags)
        }
        tableView.onRowDoubleClick = { [weak self] row, column, flags in
            self?.handleRowDoubleClick(row: row, column: column, flags: flags)
        }
        tableView.onKeyboardCommand = { [weak self] command in
            self?.handleKeyboard(command)
        }
        tableView.onBecameFirstResponder = { [weak self] in
            self?.tableBecameFirstResponder()
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleColumnDidMoveNotification(_:)),
            name: NSTableView.columnDidMoveNotification,
            object: tableView
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func rebuildColumns() {
        for column in tableView.tableColumns {
            tableView.removeTableColumn(column)
        }

        tableView.addTableColumn(makeSelectionColumn())
        for columnID in visibleColumns where columnID != .thumbnail {
            tableView.addTableColumn(makeDataColumn(for: columnID))
        }
    }

    func selectionHeaderTitle() -> String {
        allVisibleChildrenSelected ? "☑" : "☐"
    }

    private func applySelectionHighlight() {
        applyingSelection = true
        defer { applyingSelection = false }

        tableView.deselectAll(nil)
        var indexes = IndexSet()
        for (index, item) in items.enumerated() {
            guard case let .child(row) = item, selectedJobIDs.contains(row.id) else { continue }
            indexes.insert(index)
        }
        tableView.selectRowIndexes(indexes, byExtendingSelection: false)
    }

    private func scrollToJob(_ id: UUID) {
        guard let index = rowIndex(ofJob: id) else { return }
        tableView.scrollRowToVisible(index)
    }

    private func rowIndex(ofJob id: UUID) -> Int? {
        items.firstIndex { item in
            if case let .child(row) = item {
                return row.id == id
            }
            return false
        }
    }

    func isHeaderRow(_ row: Int) -> Bool {
        guard row >= 0, row < items.count else { return false }
        if case .header = items[row] {
            return true
        }
        return false
    }

    func numberOfRows(in _: NSTableView) -> Int {
        items.count
    }

    func tableView(_: NSTableView, shouldSelectRow row: Int) -> Bool {
        guard applyingSelection else { return false }
        guard row >= 0, row < items.count else { return false }
        return !isHeaderRow(row)
    }

    func tableView(_: NSTableView, mouseDownInHeaderOf tableColumn: NSTableColumn) {
        guard tableColumn.identifier == DownloadsGridColumns.selectionIdentifier else { return }
        toggleSelectAllFromHeader()
    }
}
