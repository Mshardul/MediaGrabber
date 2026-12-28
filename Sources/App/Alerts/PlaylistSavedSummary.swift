import Foundation
import GrabberKit

enum PlaylistSavedSummary {
    // A group must have saved something new, so cancelling or removing its unfinished videos is not a finish.
    static func finished(
        previous: [PlaylistGroupSnapshot],
        current: [PlaylistGroupSnapshot]
    ) -> [PlaylistGroupSnapshot] {
        let earlier = Dictionary(uniqueKeysWithValues: previous.map { ($0.id, $0) })
        return current.filter { group in
            guard let before = earlier[group.id] else { return false }
            return group.cancellableCount == 0
                && group.failedCount == 0
                && group.completedCount > before.completedCount
        }
    }
}
