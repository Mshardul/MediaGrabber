import GrabberKit

struct HealthChip: Identifiable, Equatable {
    var id: HealthCategory {
        category
    }

    let category: HealthCategory
    // Nil until the first checks arrive.
    let level: HealthLevel?
    let isBusy: Bool

    var name: String {
        switch category {
        case .connection: "Connection"
        case .signIn: "Sign-in"
        case .tools: "Tools"
        case .storage: "Storage"
        }
    }

    var iconKind: IconKind {
        switch category {
        case .connection: .connection
        case .signIn: .signIn
        case .tools: .tools
        case .storage: .storage
        }
    }

    var spokenLabel: String {
        guard let level else { return "\(name), Checking" }
        return isBusy ? "\(name), \(level.name), busy" : "\(name), \(level.name)"
    }
}
