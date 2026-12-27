import Foundation
import GrabberKit

public final class FakePluginStore: PluginStoring, @unchecked Sendable {
    public var files: Set<String> = []
    public var contents: [String: String] = [:]
    public var copies: [(from: URL, to: URL)] = []
    public var created: [URL] = []
    public var copyError: Error?

    public init() {}

    public func fileExists(atPath path: String) -> Bool {
        files.contains(path)
    }

    public func copyItem(at source: URL, to destination: URL) throws {
        if let copyError {
            throw copyError
        }
        copies.append((from: source, to: destination))
        files.insert(destination.path)
        contents[destination.path] = contents[source.path]
    }

    public func createDirectory(at url: URL) throws {
        created.append(url)
        files.insert(url.path)
    }

    public func removeItem(at url: URL) throws {
        files.remove(url.path)
        contents[url.path] = nil
    }

    public func contentsEqual(atPath path: String, andPath other: String) -> Bool {
        contents[path] == contents[other]
    }
}
