import AppKit
import GrabberKit

@MainActor
extension DownloadsGridController {
    var countingDownRows: IndexSet {
        IndexSet(items.indices.filter { index in
            guard case let .child(row) = items[index] else { return false }
            return row.isCountingDown
        })
    }

    func updateCountdownTimer() {
        guard !countingDownRows.isEmpty else {
            countdownTask?.cancel()
            countdownTask = nil
            return
        }
        guard countdownTask == nil else { return }
        countdownTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(1))
                } catch {
                    return
                }
                guard let self else { return }
                refreshCountdownCells()
            }
        }
    }

    private func refreshCountdownCells() {
        guard tableView.numberOfRows == items.count else { return }
        let columns = IndexSet(tableView.tableColumns.indices.filter { index in
            let id = DownloadsGridColumns.columnID(from: tableView.tableColumns[index].identifier)
            return id == .remark || id == .status
        })
        guard !columns.isEmpty else { return }
        tableView.reloadData(forRowIndexes: countingDownRows, columnIndexes: columns)
    }
}
