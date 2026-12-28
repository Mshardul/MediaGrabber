import AppKit
import GrabberKit
import UniformTypeIdentifiers

struct WorkspaceMediaOpening: MediaOpening {
    func players(for type: MediaType) -> [PlayerApp] {
        let content: UTType = type == .audio ? .audio : .movie
        var seen: Set<String> = []
        return NSWorkspace.shared.urlsForApplications(toOpen: content)
            .compactMap { url -> PlayerApp? in
                guard let bundleID = Bundle(url: url)?.bundleIdentifier, seen.insert(bundleID).inserted else {
                    return nil
                }
                return PlayerApp(bundleID: bundleID, name: url.deletingPathExtension().lastPathComponent)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func applicationURL(bundleID: String) -> URL? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
    }

    func open(_ file: URL, with application: URL?) async throws {
        guard let application else {
            // The workspace gives no reason here, so the nearest system error stands in.
            guard NSWorkspace.shared.open(file) else { throw CocoaError(.fileReadUnknown) }
            return
        }
        _ = try await NSWorkspace.shared.open(
            [file],
            withApplicationAt: application,
            configuration: NSWorkspace.OpenConfiguration()
        )
    }
}
