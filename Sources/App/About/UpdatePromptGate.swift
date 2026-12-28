import Foundation

enum UpdatePromptGate {
    static let interval: TimeInterval = 24 * 60 * 60

    static func isDue(last: Date?, now: Date) -> Bool {
        guard let last else { return true }
        return now.timeIntervalSince(last) >= interval
    }
}
