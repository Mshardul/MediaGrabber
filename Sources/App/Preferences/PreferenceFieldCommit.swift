import Foundation
import GrabberKit

enum PreferenceFieldCommit {
    static func filename(draft: String, saved: String) -> String {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? saved : trimmed
    }

    static func proxy(draft: String) -> FieldCommit<String?> {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .accepted(nil) }
        return ProxyAddress.isValid(trimmed)
            ? .accepted(trimmed)
            : .rejected(reason: "That proxy address isn't valid.")
    }

    static func speedLimit(draft: String) -> FieldCommit<Int> {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Int(trimmed), (1 ... 100_000).contains(value) else {
            return .rejected(reason: "Speed limit must be a whole number from 1 to 100000.")
        }
        return .accepted(value)
    }
}
