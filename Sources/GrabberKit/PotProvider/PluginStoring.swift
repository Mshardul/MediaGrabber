import Foundation

public protocol PluginStoring: Sendable {
    func fileExists(atPath: String) -> Bool
    func copyItem(at: URL, to: URL) throws
    func createDirectory(at: URL) throws
    func removeItem(at: URL) throws
    func contentsEqual(atPath: String, andPath: String) -> Bool
}

struct FoundationPluginStore: PluginStoring {
    func fileExists(atPath path: String) -> Bool {
        FileManager.default.fileExists(atPath: path)
    }

    func copyItem(at source: URL, to destination: URL) throws {
        try FileManager.default.copyItem(at: source, to: destination)
    }

    func createDirectory(at url: URL) throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func removeItem(at url: URL) throws {
        try FileManager.default.removeItem(at: url)
    }

    func contentsEqual(atPath path: String, andPath other: String) -> Bool {
        FileManager.default.contentsEqual(atPath: path, andPath: other)
    }
}
