import Foundation
@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class AppModelShieldPromptTests: XCTestCase {
    private var suiteName = ""
    private var defaults = UserDefaults.standard
    private var logDirectory: URL!

    override func setUp() async throws {
        suiteName = "mg.shieldprompt.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        logDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-shieldprompt-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: logDirectory, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: logDirectory)
    }

    private func failedProbe(
        url: String,
        shield: ShieldStatus,
        error: MetadataError = .botCheck
    ) async -> AppModel {
        let engine = FakeEngine()
        engine.stubPreview(.failure(error))
        engine.setSnapshot(QueueSnapshot(
            jobs: [], revision: 1, queueHalt: nil,
            hostRateSummary: [:], isOnline: true, shieldStatus: shield
        ))
        let model = AppModelTestHelpers.makeModel(defaults: defaults, logDirectory: logDirectory, engine: engine)
        await model.resolvePasted(url)
        return model
    }

    private let youtube = "https://www.youtube.com/watch?v=abc"

    func test_stoppedCheck_offersRestart() async {
        let model = await failedProbe(url: youtube, shield: .down)
        XCTAssertTrue(model.offersCheckRestart)
    }

    func test_missingCheck_offersNothing() async {
        let model = await failedProbe(url: youtube, shield: .missing)
        XCTAssertFalse(model.offersCheckRestart)
        XCTAssertEqual(model.probeError, ErrorClass.potProviderDown.presentation.sentence)
    }

    func test_runningCheck_offersNothing() async {
        let model = await failedProbe(url: youtube, shield: .running(port: 1))
        XCTAssertFalse(model.offersCheckRestart)
    }

    func test_otherSiteBotCheck_neverOffersOrMentionsShield() async {
        let model = await failedProbe(url: "https://vimeo.com/123", shield: .down)
        XCTAssertFalse(model.offersCheckRestart)
        XCTAssertFalse(model.probeError?.contains("shield") ?? true)
    }

    func test_youtubeFailureThatIsNotABotCheck_neverOffersShield() async {
        let model = await failedProbe(url: youtube, shield: .down, error: .unavailable)
        XCTAssertFalse(model.offersCheckRestart)
        XCTAssertEqual(model.probeError, "This video is no longer available. Open it in your browser to check.")
    }

    func test_newPasteClearsThePreviousPrompt() async {
        let model = await failedProbe(url: youtube, shield: .down)
        model.clearResolved()
        XCTAssertFalse(model.offersCheckRestart)
    }
}
