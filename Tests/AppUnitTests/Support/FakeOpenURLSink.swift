import Foundation
@testable import MediaGrabber

@MainActor
final class FakeOpenURLSink: OpenURLSink {
    private(set) var opened: [URL] = []

    nonisolated init() {}

    var succeeds = true

    func open(_ url: URL) -> Bool {
        opened.append(url)
        return succeeds
    }
}
