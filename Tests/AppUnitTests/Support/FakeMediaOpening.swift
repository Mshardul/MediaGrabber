import Foundation
@testable import GrabberKit
@testable import MediaGrabber

@MainActor
final class FakeMediaOpening: MediaOpening {
    static let videoApp = URL(fileURLWithPath: "/Applications/Video.app")
    static let audioApp = URL(fileURLWithPath: "/Applications/Audio.app")

    var installed = ["video": videoApp, "audio": audioApp]
    var succeeds = true
    private(set) var opened: [(file: URL, application: URL?)] = []

    func players(for _: MediaType) -> [PlayerApp] {
        []
    }

    func applicationURL(bundleID: String) -> URL? {
        installed[bundleID]
    }

    func open(_ file: URL, with application: URL?) async throws {
        opened.append((file, application))
        if !succeeds {
            throw CocoaError(.fileReadUnknown)
        }
    }
}
