import AppKit

@MainActor
extension DownloadsGridController {
    // Keyboard users have no pointer to hover with, so the reason opens beside the focused row.
    func showFocusedFailure() {
        failurePopover.close()
        guard items.indices.contains(keyboardFocusRow),
              case let .child(row) = items[keyboardFocusRow],
              !row.failureReason.isEmpty,
              let cell = titleView(at: keyboardFocusRow)
        else { return }
        let label = NSTextField(wrappingLabelWithString: row.failureReason)
        label.preferredMaxLayoutWidth = 320
        let content = NSStackView(views: [label])
        content.edgeInsets = NSEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)
        let controller = NSViewController()
        controller.view = content
        failurePopover.contentViewController = controller
        failurePopover.behavior = .semitransient
        failurePopover.show(relativeTo: cell.bounds, of: cell, preferredEdge: .maxY)
    }

    private func titleView(at row: Int) -> NSView? {
        let index = tableView.column(withIdentifier: DownloadsGridColumns.identifier(for: .title))
        return index < 0 ? nil : tableView.view(atColumn: index, row: row, makeIfNecessary: false)
    }
}
