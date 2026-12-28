@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class AppModelDownloadLimitTests: XCTestCase {
    private let engine = FakeEngine()
    private var suiteName = ""
    private var defaults = UserDefaults.standard

    override func setUp() async throws {
        suiteName = "mg.limit.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func makeModel(running: Int) -> AppModel {
        let model = AppModelTestHelpers.makeModel(
            defaults: defaults,
            logDirectory: TestLocations.make().logs,
            engine: engine
        )
        let jobs = (0 ..< running).map { _ in AppModelTestHelpers.jobSnapshot(state: .running) }
        model.rowStore.apply(.snapshot(QueueSnapshot(
            jobs: jobs, revision: 1, queueHalt: nil, hostRateSummary: [:], isOnline: true
        )))
        return model
    }

    func test_loweredBelowRunning_raisesOneTimedWarning() async {
        let model = makeModel(running: 3)
        await model.setMaxConcurrentDownloads(2)
        await model.setMaxConcurrentDownloads(1)
        XCTAssertEqual(
            model.alertCenter.items.map(\.text),
            ["3 still running; the new limit applies as they finish."]
        )
        XCTAssertEqual(model.alertCenter.items.first?.level, .warning)
        XCTAssertEqual(model.alertCenter.items.first?.staysUntilClosed, false)
        XCTAssertEqual(engine.limitAppliedCount, 2)
    }

    func test_limitAtOrAboveRunning_raisesNone() async {
        let model = makeModel(running: 3)
        await model.setMaxConcurrentDownloads(3)
        await model.setMaxConcurrentDownloads(4)
        XCTAssertTrue(model.alertCenter.items.isEmpty)
    }

    func test_resetAllSettings_appliesTheLimit() async {
        let model = makeModel(running: 0)
        await model.resetAllSettings()
        XCTAssertEqual(engine.limitAppliedCount, 1)
    }
}
