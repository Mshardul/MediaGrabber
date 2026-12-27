@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class AppModelGrabTests: XCTestCase {
    private let engine = FakeEngine()

    private func makeModel() -> AppModel {
        AppModel(
            engine: engine,
            prefs: Preferences(defaults: TestLocations.settings(), downloadsFolder: TestLocations.make().downloads),
            log: LogWriter(directory: TestLocations.make().logs),
            locations: TestLocations.make(),
            defaults: TestLocations.settings(),
            suppression: UserDefaultsSuppressionStore(defaults: TestLocations.settings()),
            envProbe: FakeEnvironmentProbe(ready: true)
        )
    }

    private func resolvedModel() async -> AppModel {
        engine.stubPreview(FakeMetadataProbe.success(title: "Clip"))
        let model = makeModel()
        await model.resolvePasted("https://x/y")
        return model
    }

    private func existingJob(_ state: JobState) -> UUID {
        let id = UUID()
        engine.setSnapshot(QueueSnapshot(
            jobs: [snapshot(id: id, state: state)],
            revision: 1, queueHalt: nil, hostRateSummary: [:], isOnline: true
        ))
        engine.stubNextResult(.duplicateExists(existing: id, wasCompleted: false))
        return id
    }

    private func snapshot(id: UUID, state: JobState) -> JobSnapshot {
        JobSnapshot(
            id: id, url: "https://x/y", rateHost: RateHost(urlString: "https://x/y"), title: "Clip",
            state: state, progress: nil, kind: .video(maxHeight: 1080), durationSeconds: nil,
            extractor: nil, addedAt: .distantPast, finishedAt: nil,
            destFolder: URL(fileURLWithPath: "/tmp"), outputFiles: [], sizeBytes: nil,
            actualQuality: nil, attempt: 0, cooldownUntil: nil, playerClientUsed: nil,
            playlistGroupID: nil, integrityVerdict: nil, availableActions: []
        )
    }

    func test_clearingTheLink_stopsTheCheckingState() {
        let model = makeModel()
        model.isProbing = true
        model.clearResolved()
        XCTAssertFalse(model.isProbing)
    }

    func test_grab_reportsWhetherAnythingWasQueued() async throws {
        let model = await resolvedModel()
        engine.stubNextResult(.duplicateExists(existing: UUID(), wasCompleted: false))
        let cancelled = Task { await model.grab() }
        try await pollUntil { model.pendingConfirmation != nil }
        model.resolveConfirmation(false, suppressFutures: false)
        let afterCancel = await cancelled.value
        XCTAssertFalse(afterCancel)

        engine.stubNextResult(.queued(UUID()))
        let queued = await model.grab()
        XCTAssertTrue(queued)
    }

    func test_grabbingAFailedOrCancelledLink_offersRestartOnThatRow() async throws {
        for state in [JobState.failed(.unknown(raw: "x")), .cancelled] {
            let model = await resolvedModel()
            let id = existingJob(state)
            let grab = Task { await model.grab() }
            try await pollUntil { model.pendingConfirmation != nil }
            XCTAssertEqual(model.pendingConfirmation?.confirmTitle, "Restart")
            model.resolveConfirmation(true, suppressFutures: false)
            _ = await grab.value
            XCTAssertEqual(engine.retriedIDs.last, id)
            XCTAssertEqual(model.scrollToRowID, id)
        }
    }

    func test_grabbingAnUnfinishedLink_saysItHasNotFinished() async throws {
        let model = await resolvedModel()
        _ = existingJob(.paused)
        let grab = Task { await model.grab() }
        try await pollUntil { model.pendingConfirmation != nil }
        XCTAssertEqual(model.pendingConfirmation?.message, "This link is in your list and hasn't finished.")
        model.resolveConfirmation(false, suppressFutures: false)
        _ = await grab.value
    }

    func test_aSecondDialog_waitsForTheFirst() async throws {
        let model = makeModel()
        let first = Task { await model.confirm(AppModelDialogs.duplicateConfirmation(wasCompleted: true)) }
        try await pollUntil { model.pendingConfirmation != nil }
        let second = Task { await model.confirm(AppModelDialogs.resetSettingsConfirmation()) }
        try await Task.sleep(for: .milliseconds(20))
        XCTAssertEqual(model.pendingConfirmation?.title, "Download again?")

        model.resolveConfirmation(true, suppressFutures: false)
        let firstAnswer = await first.value
        try await pollUntil { model.pendingConfirmation != nil }
        model.resolveConfirmation(false, suppressFutures: false)
        let secondAnswer = await second.value

        XCTAssertTrue(firstAnswer)
        XCTAssertFalse(secondAnswer)
    }
}
