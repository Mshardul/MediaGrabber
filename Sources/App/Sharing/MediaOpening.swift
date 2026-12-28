import Foundation
import GrabberKit

struct PlayerApp: Equatable, Sendable {
    let bundleID: String
    let name: String
}

@MainActor
protocol MediaOpening {
    func players(for type: MediaType) -> [PlayerApp]
    func applicationURL(bundleID: String) -> URL?
    // Opens with the given app, or the Mac's default when nil.
    func open(_ file: URL, with application: URL?) async throws
}
