import AppKit
import GrabberKit

@MainActor
extension DownloadsGridController {
    var appearance: CellAppearance {
        CellAppearance(kind: theme.kind, palette: theme.palette)
    }

    var presentationContext: PresentationContext {
        PresentationContext(
            selectedJobIDs: selectedJobIDs,
            showThumbnail: visibleColumns.contains(.thumbnail),
            now: .now
        )
    }

    func gridColumn(for tableColumn: NSTableColumn) -> GridColumn? {
        if tableColumn.identifier == DownloadsGridColumns.selectionIdentifier {
            return .selection
        }
        return DownloadsGridColumns.columnID(from: tableColumn.identifier).map(GridColumn.data)
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard let tableColumn, row >= 0, row < items.count,
              let column = gridColumn(for: tableColumn)
        else { return nil }
        let content = GridCellPresenter.content(for: items[row], column: column, context: presentationContext)
        let cell = makeCell(for: content, in: tableView)
        cell.send = { [weak self] intent in
            self?.perform(intent)
        }
        cell.show(content, appearance: appearance, tokens: tokens)
        return cell
    }

    func tableView(_: NSTableView, didAdd rowView: NSTableRowView, forRow row: Int) {
        rowView.needsLayout = true
        refreshKeyboardChrome(row: row, focusRow: keyboardFocusRow)
    }

    func tableView(_: NSTableView, heightOfRow row: Int) -> CGFloat {
        isHeaderRow(row) ? 48 : 41
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let view = tableView.makeView(
            withIdentifier: NSUserInterfaceItemIdentifier("grid-row"),
            owner: nil
        ) as? GridRowView ?? GridRowView()
        view.identifier = NSUserInterfaceItemIdentifier("grid-row")
        view.tokens = tokens
        view.isGroupHeader = isHeaderRow(row)
        view.isKeyboardFocused = row == keyboardFocusRow
        return view
    }

    private func perform(_ intent: GridIntent) {
        switch intent {
        case let .row(id, action):
            onAction?(id, action)
        case let .group(id, action):
            onPlaylistGroupAction?(id, action)
        case let .toggleSelection(id):
            toggleSelection(of: id)
        case let .setCollapsed(id, collapsed):
            onTogglePlaylistGroupCollapsed?(id, collapsed)
        }
    }

    private func makeCell(for content: CellContent, in tableView: NSTableView) -> any GridCell {
        switch content {
        case .empty, .text:
            reused("text-cell", in: tableView, make: makeLabel)
        case .title:
            reused("title-cell", in: tableView) { GridTitleCellView() }
        case .status:
            reused("status-cell", in: tableView) { GridStatusCellView() }
        case .progress:
            reused("progress-cell", in: tableView) { GridProgressCellView() }
        case .actions:
            reused("actions-cell", in: tableView) { GridActionsCellView() }
        case .checkbox:
            reused("sel-box", in: tableView, make: makeCheckboxField)
        case .disclosure:
            reused("disclosure", in: tableView) { GridDisclosureButton(frame: .zero) }
        case .groupTitle:
            reused("group-title", in: tableView) { GridGroupTitleCellView() }
        case .groupActions:
            reused("group-actions", in: tableView) { GridGroupActionsCellView() }
        }
    }

    private func reused<Cell: GridCell>(
        _ name: String,
        in tableView: NSTableView,
        make: () -> Cell
    ) -> Cell {
        let identifier = NSUserInterfaceItemIdentifier(name)
        if let cell = tableView.makeView(withIdentifier: identifier, owner: nil) as? Cell {
            return cell
        }
        let cell = make()
        cell.identifier = identifier
        return cell
    }

    private func makeCheckboxField() -> GridCheckboxField {
        let field = GridCheckboxField(labelWithString: "")
        field.drawsBackground = false
        field.isBordered = false
        return field
    }

    private func makeLabel() -> GridLabelField {
        let field = GridLabelField(labelWithString: "")
        field.lineBreakMode = .byTruncatingTail
        field.drawsBackground = false
        field.isBordered = false
        field.isEditable = false
        field.isSelectable = false
        return field
    }
}
