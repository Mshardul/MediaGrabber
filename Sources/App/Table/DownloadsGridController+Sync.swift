import AppKit
import GrabberKit

@MainActor
extension DownloadsGridController {
    // Inserts, removes and moves rows by id, so surviving rows keep their views.
    func applyMembership(_ next: [VisibleItem]) -> Bool {
        let oldIDs = items.map(\.id)
        let newIDs = next.map(\.id)
        guard oldIDs != newIDs else {
            items = next
            return false
        }

        tableView.beginUpdates()
        let nextSet = Set(newIDs)
        for index in items.indices.reversed() where !nextSet.contains(items[index].id) {
            items.remove(at: index)
            tableView.removeRows(at: IndexSet(integer: index), withAnimation: [])
        }
        let kept = Set(items.map(\.id))
        for (index, item) in next.enumerated() where !kept.contains(item.id) {
            items.insert(item, at: index)
            tableView.insertRows(at: IndexSet(integer: index), withAnimation: [])
        }
        for (index, id) in newIDs.enumerated() where items[index].id != id {
            guard let from = items.firstIndex(where: { $0.id == id }) else { continue }
            let moved = items.remove(at: from)
            items.insert(moved, at: index)
            tableView.moveRow(at: from, to: index)
        }
        tableView.endUpdates()
        items = next
        return true
    }

    // Shows fresh content in every cell that exists and returns the rows that redrew.
    @discardableResult
    func refreshVisibleCells() -> IndexSet {
        var redrawn = IndexSet()
        let context = presentationContext
        let look = appearance
        tableView.enumerateAvailableRowViews { rowView, row in
            guard row >= 0, row < self.items.count else { return }
            for (index, tableColumn) in self.tableView.tableColumns.enumerated() {
                guard let column = self.gridColumn(for: tableColumn),
                      let cell = rowView.view(atColumn: index) as? any GridCell
                else { continue }
                let content = GridCellPresenter.content(for: self.items[row], column: column, context: context)
                if cell.show(content, appearance: look, tokens: self.tokens) {
                    redrawn.insert(row)
                }
            }
        }
        return redrawn
    }
}
