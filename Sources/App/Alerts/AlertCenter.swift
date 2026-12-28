import Foundation
import Observation

@MainActor
@Observable
final class AlertCenter {
    private static let shownLimit = 3

    private(set) var items: [AlertItem] = []
    private let autoDismissDelay: Duration
    private var dismissTasks: [UUID: Task<Void, Never>] = [:]
    private var announced: Set<UUID> = []

    init(autoDismissDelay: Duration = .seconds(4)) {
        self.autoDismissDelay = autoDismissDelay
    }

    var shown: [AlertItem] {
        Array(items.prefix(Self.shownLimit))
    }

    func enqueue(_ item: AlertItem) {
        if let key = item.replaceKey {
            for id in items.filter({ $0.replaceKey == key }).map(\.id) {
                dismiss(id)
            }
        }
        items.insert(item, at: 0)
        updateClocks()
    }

    func dismiss(_ id: UUID) {
        items.removeAll { $0.id == id }
        announced.remove(id)
        updateClocks()
    }

    func takeUnannounced() -> [AlertItem] {
        let fresh = items.filter { !announced.contains($0.id) }
        announced.formUnion(fresh.map(\.id))
        return fresh
    }

    // Time runs only while an alert can be seen, so none expires behind newer ones.
    private func updateClocks() {
        let timed = Set(shown.filter { !$0.staysUntilClosed }.map(\.id))
        for (id, task) in dismissTasks where !timed.contains(id) {
            task.cancel()
            dismissTasks[id] = nil
        }
        for id in timed where dismissTasks[id] == nil {
            dismissTasks[id] = Task { [weak self, autoDismissDelay] in
                // Sleep only throws on cancellation, which the check below covers.
                try? await Task.sleep(for: autoDismissDelay)
                guard !Task.isCancelled else { return }
                self?.dismiss(id)
            }
        }
    }
}
