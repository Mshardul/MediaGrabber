import Foundation

// Removes what the reset dialog names: the queue, the history and the preferences.
enum DebugStateReset {
    private static let files = ["queue.json", "history.json", "columns.json"]

    static func run(queueStore: URL, settings: UserDefaults, settingsDomain: String) throws {
        settings.removePersistentDomain(forName: settingsDomain)
        for name in files {
            let url = queueStore.appendingPathComponent(name)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            try FileManager.default.removeItem(at: url)
        }
    }
}
