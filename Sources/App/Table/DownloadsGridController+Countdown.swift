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
                if refreshVisibleCells().contains(keyboardFocusRow) {
                    refreshKeyboardChrome()
                }
            }
        }
    }
}
