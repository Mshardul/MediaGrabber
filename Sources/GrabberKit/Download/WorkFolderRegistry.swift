import Foundation

// Every working folder the app made, so cleanup never deletes one it did not create.
struct WorkFolderRegistry {
    private let file: URL

    init(locations: AppLocations) {
        file = locations.applicationSupport.appendingPathComponent("workfolders.json")
    }

    func entries() throws -> [UUID: URL] {
        guard FileManager.default.fileExists(atPath: file.path) else { return [:] }
        let paths = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: file))
        var entries: [UUID: URL] = [:]
        for (key, path) in paths {
            guard let id = UUID(uuidString: key) else { continue }
            entries[id] = URL(fileURLWithPath: path, isDirectory: true)
        }
        return entries
    }

    func add(_ id: UUID, _ folder: URL) throws {
        var entries = try entries()
        entries[id] = folder
        try save(entries)
    }

    func remove(_ id: UUID) throws {
        var entries = try entries()
        guard entries.removeValue(forKey: id) != nil else { return }
        try save(entries)
    }

    // A folder sits two levels under its volume's folder, which is gone when the volume is not mounted.
    static func isReachable(_ folder: URL) -> Bool {
        FileManager.default.fileExists(atPath: folder.deletingLastPathComponent().deletingLastPathComponent().path)
    }

    // One on a volume that is away stays listed, so it is not forgotten.
    func delete(_ folder: URL, id: UUID) throws {
        guard Self.isReachable(folder) else { return }
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
        let parent = folder.deletingLastPathComponent()
        if parent.lastPathComponent == ".MediaGrabber" {
            // Fails while other jobs' folders are still in it, which is what should keep it.
            _ = rmdir(parent.path)
        }
        try remove(id)
    }

    // A damaged list would fail every download, so it is set aside and rebuilt from the home volume's folders.
    func repairIfDamaged() throws -> Bool {
        do {
            _ = try entries()
            return false
        } catch is DecodingError {
            guard UnreadableFileBackup.preserve(file) != nil else { throw CocoaError(.fileWriteUnknown) }
            let working = file.deletingLastPathComponent().appendingPathComponent("Working", isDirectory: true)
            var found: [UUID: URL] = [:]
            if FileManager.default.fileExists(atPath: working.path) {
                for name in try FileManager.default.contentsOfDirectory(atPath: working.path) {
                    guard let id = UUID(uuidString: name) else { continue }
                    found[id] = working.appendingPathComponent(name, isDirectory: true)
                }
            }
            try save(found)
            return true
        }
    }

    private func save(_ entries: [UUID: URL]) throws {
        let paths = Dictionary(uniqueKeysWithValues: entries.map { ($0.key.uuidString, $0.value.path) })
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try JSONEncoder().encode(paths).write(to: file, options: .atomic)
    }
}
