import Foundation
import GrabberKit

struct AlertItem: Identifiable, Sendable {
    let id: UUID
    let level: HealthLevel
    let text: String
    let actionTitle: String?
    let action: (@Sendable () async -> Void)?
    let staysUntilClosed: Bool

    // An alert that stays holds a cause and a fix, which must not be cut off.
    var lineLimit: Int? {
        staysUntilClosed ? nil : 1
    }

    init(
        id: UUID = UUID(),
        level: HealthLevel,
        text: String,
        actionTitle: String? = nil,
        action: (@Sendable () async -> Void)? = nil,
        staysUntilClosed: Bool = false
    ) {
        self.id = id
        self.level = level
        self.text = text
        self.actionTitle = actionTitle
        self.action = action
        self.staysUntilClosed = staysUntilClosed
    }
}
