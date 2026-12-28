/// How serious a health finding is, declared from harmless to most harmful.
public enum HealthLevel: Int, Comparable, Sendable, CaseIterable {
    case healthy, warning, problem, blocked

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
