import Foundation
import GrabberKit

@MainActor
struct LastCheckStore {
    // Not a setting, so a settings reset leaves it alone.
    static let key = "mg.lastCheck"

    let defaults: UserDefaults
    let log: LogWriter

    func load() async -> LastCheck? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        do {
            return try JSONDecoder().decode(LastCheck.self, from: data)
        } catch {
            await log.log(.lastCheckUnreadable(error: error.localizedDescription), level: .warn)
            return nil
        }
    }

    func save(_ check: LastCheck) {
        // Two plain values, so encoding them cannot fail.
        guard let data = try? JSONEncoder().encode(check) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
