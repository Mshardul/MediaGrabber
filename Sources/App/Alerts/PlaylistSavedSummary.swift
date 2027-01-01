import Foundation
import GrabberKit

enum PlaylistSavedSummary {
    // Only a new save finishes a group, so cancelling does not; one waiting for a name is reported once answered.
    static func finished(
        previous: [PlaylistGroupSnapshot],
        current: [PlaylistGroupSnapshot],
        waiting: Set<UUID> = [],
        wasWaiting: Set<UUID> = []
    ) -> [PlaylistGroupSnapshot] {
        let earlier = Dictionary(uniqueKeysWithValues: previous.map { ($0.id, $0) })
        return current.filter { group in
            guard let before = earlier[group.id] else { return false }
            let savedSomething = group.completedCount > before.completedCount
                || (wasWaiting.contains(group.id) && group.completedCount > 0)
            return group.cancellableCount == 0
                && group.failedCount == 0
                && !waiting.contains(group.id)
                && savedSomething
        }
    }
}
