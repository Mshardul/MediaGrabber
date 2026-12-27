import Foundation
@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class AppModelRowActionTests: XCTestCase {
    private var defaults = UserDefaults.standard
    private var suiteName = ""
    private var logDirectory: URL!

    override func setUp() async throws {
        suiteName = "mg.rowactions.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        logDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-rowactions-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: logDirectory, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: logDirectory)
    }

    private func makeModel(
        engine: FakeEngine = FakeEngine(),
        openURLSink: FakeOpenURLSink = FakeOpenURLSink(),
        revealSink: FakeRevealSink = FakeRevealSink(),
        locations: AppLocations = TestLocations.make()
    ) -> AppModel {
        AppModelTestHelpers.makeModel(
            defaults: defaults,
            logDirectory: logDirectory,
            engine: engine,
            revealSink: revealSink,
            openURLSink: openURLSink,
            locations: locations
        )
    }

    func test_consumerTask_appliesEventsToRowStore() async throws {
        let engine = FakeEngine()
        let model = makeModel(engine: engine)
        await model.onAppear()

        let job = AppModelTestHelpers.jobSnapshot()
        engine.emit(.snapshot(QueueSnapshot(
            jobs: [job],
            revision: 1,
            queueHalt: nil,
            hostRateSummary: [:],
            isOnline: true
        )))

        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(model.rowStore.rows.count, 1)
        XCTAssertEqual(model.rowStore.rows.first?.id, job.id)
    }

    func test_handleRowAction_eachActionReachesItsOwnCall() async throws {
        let engine = FakeEngine()
        let opened = FakeOpenURLSink()
        let revealed = FakeRevealSink()
        let model = makeModel(engine: engine, openURLSink: opened, revealSink: revealed)
        let file = logDirectory.appendingPathComponent("Clip.mp4")
        FileManager.default.createFile(atPath: file.path, contents: Data("x".utf8))
        // Cancelled, so Remove needs no confirmation.
        let job = AppModelTestHelpers.jobSnapshot(outputFiles: [file], state: .cancelled)
        model.rowStore.apply(.snapshot(QueueSnapshot(
            jobs: [job], revision: 1, queueHalt: nil, hostRateSummary: [:], isOnline: true
        )))

        for action in [RowAction.pause, .resume, .cancel, .forceStart, .reveal, .openInBrowser, .remove] {
            await model.handleRowAction(job.id, action: action)
        }

        XCTAssertEqual(engine.pausedIDs, [job.id])
        XCTAssertEqual(engine.resumedIDs, [job.id])
        XCTAssertEqual(engine.cancelledIDs, [job.id])
        XCTAssertEqual(engine.forceStartedIDs, [job.id])
        XCTAssertEqual(revealed.revealed, [file])
        XCTAssertEqual(opened.opened, try [XCTUnwrap(URL(string: job.url))])
        XCTAssertEqual(engine.removedIDs, [job.id])
    }

    func test_handleRowAction_retryCallsEngineRetry() async {
        let engine = FakeEngine()
        let model = makeModel(engine: engine)
        let id = UUID()
        await model.handleRowAction(id, action: .retry)
        XCTAssertEqual(engine.retriedIDs, [id])
    }

    func test_handleRowAction_showLogExistingFileOpensIt() async throws {
        let sink = FakeOpenURLSink()
        let locations = TestLocations.make()
        try FileManager.default.createDirectory(at: locations.jobLogs, withIntermediateDirectories: true)
        let id = UUID()
        let file = locations.jobLogs.appendingPathComponent("\(id.uuidString).log")
        FileManager.default.createFile(atPath: file.path, contents: Data("log".utf8))
        let model = makeModel(openURLSink: sink, locations: locations)

        await model.handleRowAction(id, action: .showLog)
        XCTAssertEqual(sink.opened, [file])
        XCTAssertNil(model.pendingConfirmation)
    }

    func test_handleRowAction_showLogMissingFileShowsNoticeAndLogs() async throws {
        let locations = TestLocations.make()
        try FileManager.default.createDirectory(at: locations.jobLogs, withIntermediateDirectories: true)
        let model = makeModel(locations: locations)
        let id = UUID()

        let action = Task { await model.handleRowAction(id, action: .showLog) }
        try await pollUntil { model.pendingConfirmation != nil }
        XCTAssertNil(model.pendingConfirmation?.cancelTitle)
        model.resolveConfirmation(true, suppressFutures: false)
        await action.value
        XCTAssertTrue(
            try AppModelTestHelpers.logContainsEvent("show_log.target_missing", in: logDirectory)
        )
    }
}
