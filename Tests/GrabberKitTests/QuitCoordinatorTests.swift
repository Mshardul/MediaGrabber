@testable import GrabberKit
import TestSupport
import XCTest

final class QuitCoordinatorTests: XCTestCase {
    private func makeCoordinator(
        engine: FakeEngine,
        persistence: FakeQueuePersisting = FakeQueuePersisting(),
        confirmer: FakeConfirmer = FakeConfirmer(answering: true)
    ) -> QuitCoordinator {
        QuitCoordinator(engine: engine, persistence: persistence, confirmer: confirmer)
    }

    func test_activeJobs_promptsConfirm_cancelStopsQuit() async {
        let engine = FakeEngine()
        engine.setHasActiveJobs(true)
        let confirmer = FakeConfirmer(answering: false)
        let coordinator = makeCoordinator(engine: engine, confirmer: confirmer)

        let shouldQuit = await coordinator.requestTerminate()

        XCTAssertFalse(shouldQuit)
        XCTAssertFalse(engine.shutdownCalled)
        XCTAssertEqual(confirmer.seenRequests.count, 1)
    }

    func test_activeJobs_confirmProceeds_flushThenShutdownThenTrue() async {
        let engine = FakeEngine()
        engine.setHasActiveJobs(true)
        let persistence = FakeQueuePersisting()
        let coordinator = makeCoordinator(engine: engine, persistence: persistence)

        let shouldQuit = await coordinator.requestTerminate()

        XCTAssertTrue(shouldQuit)
        XCTAssertEqual(persistence.flushCount, 1)
        XCTAssertTrue(engine.shutdownCalled)
    }

    func test_queueHaltNonNil_promptsEvenWithNoActiveJobs() async {
        let engine = FakeEngine()
        engine.setSnapshot(QueueSnapshot(
            jobs: [],
            revision: 1,
            queueHalt: .depMissing,
            hostRateSummary: [:],
            isOnline: true
        ))
        let confirmer = FakeConfirmer(answering: false)
        let coordinator = makeCoordinator(engine: engine, confirmer: confirmer)

        let shouldQuit = await coordinator.requestTerminate()

        XCTAssertFalse(shouldQuit)
        XCTAssertEqual(confirmer.seenRequests.count, 1)
        XCTAssertEqual(confirmer.seenRequests[0].title, "Quit MediaGrabber?")
    }

    func test_quitMessageIsTheSameForEveryHalt() async {
        let halts: [QueueHaltReason?] = [nil, .depMissing, .networkDown, .circuitOpen]
        var messages: Set<String> = []
        for halt in halts {
            let engine = FakeEngine()
            engine.setHasActiveJobs(true)
            engine.setSnapshot(QueueSnapshot(
                jobs: [], revision: 1, queueHalt: halt, hostRateSummary: [:], isOnline: true
            ))
            let confirmer = FakeConfirmer(answering: false)
            _ = await makeCoordinator(engine: engine, confirmer: confirmer).requestTerminate()
            XCTAssertEqual(confirmer.seenRequests.count, 1)
            messages.formUnion(confirmer.seenRequests.map(\.message))
        }
        XCTAssertEqual(messages, ["Unfinished downloads stay in your list for next time."])
    }

    func test_purelyQueuedNoHalt_noPrompt_flushShutdownTrue() async {
        let engine = FakeEngine()
        let persistence = FakeQueuePersisting()
        let confirmer = FakeConfirmer(answering: false)
        let coordinator = makeCoordinator(
            engine: engine,
            persistence: persistence,
            confirmer: confirmer
        )

        let shouldQuit = await coordinator.requestTerminate()

        XCTAssertTrue(shouldQuit)
        XCTAssertTrue(confirmer.seenRequests.isEmpty)
        XCTAssertEqual(persistence.flushCount, 1)
        XCTAssertTrue(engine.shutdownCalled)
    }

    func test_abandonWithoutSaving_skipsPromptAndFlush() async {
        let engine = FakeEngine()
        engine.setHasActiveJobs(true)
        let persistence = FakeQueuePersisting()
        let confirmer = FakeConfirmer(answering: false)
        let coordinator = makeCoordinator(
            engine: engine,
            persistence: persistence,
            confirmer: confirmer
        )

        coordinator.abandonWithoutSaving()
        let shouldQuit = await coordinator.requestTerminate()

        XCTAssertTrue(shouldQuit)
        XCTAssertTrue(confirmer.seenRequests.isEmpty)
        XCTAssertEqual(persistence.flushCount, 0)
        XCTAssertTrue(engine.shutdownCalled)
    }

    func test_flushFailure_isShownAndCancelStopsQuit() async {
        let engine = FakeEngine()
        let persistence = FakeQueuePersisting()
        persistence.stubFlushFailures(["The download list couldn't be saved."])
        let confirmer = FakeConfirmer(answering: false)
        let coordinator = makeCoordinator(engine: engine, persistence: persistence, confirmer: confirmer)

        let shouldQuit = await coordinator.requestTerminate()

        XCTAssertFalse(shouldQuit)
        XCTAssertFalse(engine.shutdownCalled)
        XCTAssertEqual(confirmer.seenRequests.first?.details, "The download list couldn't be saved.")
    }

    func test_agreedQuit_isNotAskedAgain() async {
        let engine = FakeEngine()
        engine.setHasActiveJobs(true)
        let persistence = FakeQueuePersisting()
        let confirmer = FakeConfirmer(answering: true)
        let coordinator = makeCoordinator(engine: engine, persistence: persistence, confirmer: confirmer)

        let agreed = await coordinator.agreeToQuit()
        XCTAssertTrue(agreed)
        XCTAssertFalse(engine.shutdownCalled)
        let shouldQuit = await coordinator.requestTerminate()

        XCTAssertTrue(shouldQuit)
        XCTAssertEqual(confirmer.seenRequests.count, 1)
        XCTAssertEqual(persistence.flushCount, 2)
        XCTAssertTrue(engine.shutdownCalled)
    }

    func test_agreement_coversDownloadsThatStartAfterwards() async {
        let engine = FakeEngine()
        let confirmer = FakeConfirmer(answering: false)
        let coordinator = makeCoordinator(engine: engine, confirmer: confirmer)

        _ = await coordinator.agreeToQuit()
        engine.setHasActiveJobs(true)
        let shouldQuit = await coordinator.requestTerminate()

        XCTAssertTrue(shouldQuit)
        XCTAssertTrue(confirmer.seenRequests.isEmpty)
    }

    func test_refusedAgreement_leavesTheQuestionForTheNextQuit() async {
        let engine = FakeEngine()
        engine.setHasActiveJobs(true)
        let confirmer = FakeConfirmer(answering: false)
        let coordinator = makeCoordinator(engine: engine, confirmer: confirmer)

        let agreed = await coordinator.agreeToQuit()
        let shouldQuit = await coordinator.requestTerminate()

        XCTAssertFalse(agreed)
        XCTAssertFalse(shouldQuit)
        XCTAssertEqual(confirmer.seenRequests.count, 2)
    }

    func test_withdrawnAgreement_asksAgain() async {
        let engine = FakeEngine()
        engine.setHasActiveJobs(true)
        let confirmer = FakeConfirmer(answering: true)
        let coordinator = makeCoordinator(engine: engine, confirmer: confirmer)

        _ = await coordinator.agreeToQuit()
        coordinator.withdrawAgreement()
        _ = await coordinator.requestTerminate()

        XCTAssertEqual(confirmer.seenRequests.count, 2)
    }

    func test_saveFailure_isAskedWhenAgreeingAndCancelRefuses() async {
        let engine = FakeEngine()
        let persistence = FakeQueuePersisting()
        persistence.stubFlushFailures(["The download list couldn't be saved."])
        let confirmer = FakeConfirmer(answering: false)
        let coordinator = makeCoordinator(engine: engine, persistence: persistence, confirmer: confirmer)

        let agreed = await coordinator.agreeToQuit()

        XCTAssertFalse(agreed)
        XCTAssertEqual(confirmer.seenRequests.first?.details, "The download list couldn't be saved.")
    }

    func test_flushFailure_confirmedStillQuits() async {
        let engine = FakeEngine()
        let persistence = FakeQueuePersisting()
        persistence.stubFlushFailures(["The download list couldn't be saved."])
        let coordinator = makeCoordinator(engine: engine, persistence: persistence)

        let shouldQuit = await coordinator.requestTerminate()

        XCTAssertTrue(shouldQuit)
        XCTAssertTrue(engine.shutdownCalled)
    }
}

private final class FakeEngine: DownloadEngineProtocol, @unchecked Sendable {
    private let box = LockedBox(State())
    let events = AsyncStream<QueueEvent> { $0.finish() }

    private struct State {
        var hasActive = false
        var snapshot = QueueSnapshot(
            jobs: [], revision: 0, queueHalt: nil,
            hostRateSummary: [:], isOnline: true
        )
        var shutdownCalled = false
    }

    var shutdownCalled: Bool {
        box.read { $0.shutdownCalled }
    }

    func setHasActiveJobs(_ value: Bool) {
        box.mutate { $0.hasActive = value }
    }

    func setSnapshot(_ snapshot: QueueSnapshot) {
        box.mutate { $0.snapshot = snapshot }
    }

    func currentSnapshot() async -> QueueSnapshot {
        box.read { $0.snapshot }
    }

    func hasActiveJobs() async -> Bool {
        box.read { $0.hasActive }
    }

    func submit(
        _: DownloadRequest,
        force _: Bool,
        prefetchedMetadata _: MediaMetadata?
    ) async -> SubmitResult {
        .queued(UUID())
    }

    func submitPlaylistItems(_: [PlaylistSubmitItem]) async -> [UUID] {
        []
    }

    func restore(active _: [PersistedJob], history _: [PersistedJob]) async {}
    func revalidate() async {}
    func pause(_: UUID) async {}
    func resume(_: UUID) async {}
    func retry(_: UUID) async {}
    func retryWithCookies(_: UUID) async {}
    func setPasscode(_: String, for _: String) async {}
    func retryWithPasscode(_: UUID, passcode _: String) async {}
    func cancel(_: UUID) async {}
    func remove(_: UUID) async {}
    func resolveNameClash(_: UUID, _: NameChoice) async {}
    func forceStart(_: UUID) async {}
    func willForceStartEvict(_: UUID) async -> Bool {
        false
    }

    func resetCircuit(_: RateHost) async {}
    func resetAllCircuits() async {}
    func applyConcurrencyLimit() async {}
    func diagnostics() async -> EngineDiagnostics {
        EngineDiagnostics()
    }

    func recheckNetwork() async -> Bool {
        true
    }

    func upsertPlaylistGroup(_: PersistedPlaylistGroup) async {}
    func setPlaylistGroupCollapsed(id _: UUID, _: Bool) async {}
    func loadPlaylistGroupsFromPersistence() async {}

    func preview(
        _: String,
        onWait _: (@Sendable (Date?) -> Void)?
    ) async -> Result<MediaMetadata, MetadataError> {
        .failure(.network)
    }

    func previewPlaylist(
        _: String,
        onWait _: (@Sendable (Date?) -> Void)?
    ) async -> Result<PlaylistDump, MetadataError> {
        .failure(.malformedOutput)
    }

    func ensureShield() async {}
    func restartShield() async -> Bool {
        true
    }

    func shutdown() async {
        box.mutate { $0.shutdownCalled = true }
    }
}
