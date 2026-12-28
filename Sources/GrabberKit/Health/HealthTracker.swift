import Foundation

public struct HealthTracker: Sendable {
    public struct Change: Equatable, Sendable {
        public let appeared: [HealthIssue]
        public let cleared: [HealthIssue.ID]
    }

    public private(set) var issues: [HealthIssue] = []
    private var firstSeen: [HealthIssue.ID: Date] = [:]

    public init() {}

    /// Replaces the list with the current problems and reports which identities are new or gone.
    public mutating func update(_ current: [HealthIssue], at now: Date) -> Change {
        let currentIDs = Set(current.map(\.id))
        let cleared = issues.map(\.id).filter { !currentIDs.contains($0) }
        let known = firstSeen
        firstSeen = Dictionary(uniqueKeysWithValues: current.map { ($0.id, known[$0.id] ?? now) })
        issues = current.enumerated().sorted { lhs, rhs in
            if lhs.element.level != rhs.element.level {
                return lhs.element.level > rhs.element.level
            }
            let lhsSeen = firstSeen[lhs.element.id] ?? now
            let rhsSeen = firstSeen[rhs.element.id] ?? now
            return lhsSeen == rhsSeen ? lhs.offset < rhs.offset : lhsSeen > rhsSeen
        }.map(\.element)
        return Change(appeared: issues.filter { known[$0.id] == nil }, cleared: cleared)
    }

    public func issues(in category: HealthCategory) -> [HealthIssue] {
        issues.filter { $0.category == category }
    }

    public func level(of category: HealthCategory) -> HealthLevel {
        issues(in: category).map(\.level).max() ?? .healthy
    }
}
