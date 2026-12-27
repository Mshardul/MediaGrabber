@testable import MediaGrabber
import XCTest

final class DebugStateResetTests: XCTestCase {
    func test_wipesQueueHistoryAndPreferencesButNothingElse() throws {
        let store = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-reset-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: store, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: store) }
        for name in ["queue.json", "history.json", "columns.json", "other"] {
            try Data("x".utf8).write(to: store.appendingPathComponent(name))
        }
        let domain = "mg.reset.\(UUID().uuidString)"
        let settings = try XCTUnwrap(UserDefaults(suiteName: domain))
        settings.set(true, forKey: "kept")

        try DebugStateReset.run(queueStore: store, settings: settings, settingsDomain: domain)

        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: store.path), ["other"])
        XCTAssertNil(settings.object(forKey: "kept"))
    }
}
