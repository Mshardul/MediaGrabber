import Foundation
@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class AppModelJobTransitionsTests: XCTestCase {
    private var suiteName = ""
    private var defaults = UserDefaults.standard
    private var logDirectory: URL!

    override func setUp() async throws {
        suiteName = "mg.appmodel.transitions.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        logDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-appmodel-transitions-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: logDirectory, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: logDirectory)
    }

    private func makeModel(
        engine: FakeEngine = FakeEngine(),
        notificationRouter: (any NotificationRouting)? = nil
    ) -> AppModel {
        AppModelTestHelpers.makeModel(
            defaults: defaults,
            logDirectory: logDirectory,
            engine: engine,
            notificationRouter: notificationRouter
        )
    }

    func test_jobTransitionToCompleted_whileActive_enqueuesSavedAlert() async throws {
        let engine = FakeEngine()
        let model = makeModel(engine: engine)
        model.isAppActive = { true }

        let jobID = UUID()
        let running = AppModelTestHelpers.jobSnapshot(id: jobID, state: .running)
        engine.emit(.snapshot(QueueSnapshot(
            jobs: [running], revision: 1, queueHalt: nil,
            hostRateSummary: [:], isOnline: true
        )))
        model.startConsumerForTesting()
        try await Task.sleep(for: .milliseconds(50))

        let completed = AppModelTestHelpers.jobSnapshot(id: jobID, state: .completed)
        engine.emit(.snapshot(QueueSnapshot(
            jobs: [completed], revision: 2, queueHalt: nil,
            hostRateSummary: [:], isOnline: true
        )))
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(model.alertCenter.items.count, 1)
        XCTAssertEqual(model.alertCenter.items.first?.text, "Clip saved")
        XCTAssertEqual(model.alertCenter.items.first?.level, .healthy)
    }

    func test_jobTransitionToFailed_whileBackgrounded_firesNotificationNotAlert() async throws {
        let engine = FakeEngine()
        let router = FakeNotificationRouter()
        let model = makeModel(engine: engine, notificationRouter: router)
        model.isAppActive = { false }

        let jobID = UUID()
        let running = AppModelTestHelpers.jobSnapshot(id: jobID, state: .running)
        engine.emit(.snapshot(QueueSnapshot(
            jobs: [running], revision: 1, queueHalt: nil,
            hostRateSummary: [:], isOnline: true
        )))
        model.startConsumerForTesting()
        try await Task.sleep(for: .milliseconds(50))

        let failed = AppModelTestHelpers.jobSnapshot(id: jobID, state: .failed(.networkDown))
        engine.emit(.snapshot(QueueSnapshot(
            jobs: [failed], revision: 2, queueHalt: nil,
            hostRateSummary: [:], isOnline: true
        )))
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(model.alertCenter.items.count, 0)
        XCTAssertEqual(router.notifiedFailures.count, 1)
    }

    func test_failureNotificationSaysWhatTheRowSays() async throws {
        let engine = FakeEngine()
        let router = FakeNotificationRouter()
        let model = makeModel(engine: engine, notificationRouter: router)
        model.isAppActive = { false }

        let jobID = UUID()
        let url = "https://www.youtube.com/watch?v=x"
        let running = AppModelTestHelpers.jobSnapshot(id: jobID, url: url, state: .running)
        engine.emit(.snapshot(QueueSnapshot(
            jobs: [running], revision: 1, queueHalt: nil,
            hostRateSummary: [:], isOnline: true, shieldStatus: .down
        )))
        model.startConsumerForTesting()
        try await pollUntil { model.rowStore.rows.count == 1 }

        let failed = AppModelTestHelpers.jobSnapshot(id: jobID, url: url, state: .failed(.botCheck))
        engine.emit(.snapshot(QueueSnapshot(
            jobs: [failed], revision: 2, queueHalt: nil,
            hostRateSummary: [:], isOnline: true, shieldStatus: .down
        )))
        try await pollUntil { !router.notifiedFailures.isEmpty }

        XCTAssertEqual(router.notifiedFailures.first?.reason, ErrorClass.potProviderDown.presentation.sentence)
    }

    func test_jobTransitionToFailed_whileActive_doesNotAlertOrNotify() async throws {
        let engine = FakeEngine()
        let router = FakeNotificationRouter()
        let model = makeModel(engine: engine, notificationRouter: router)
        model.isAppActive = { true }

        let jobID = UUID()
        let running = AppModelTestHelpers.jobSnapshot(id: jobID, state: .running)
        engine.emit(.snapshot(QueueSnapshot(
            jobs: [running], revision: 1, queueHalt: nil,
            hostRateSummary: [:], isOnline: true
        )))
        model.startConsumerForTesting()
        try await Task.sleep(for: .milliseconds(50))

        let failed = AppModelTestHelpers.jobSnapshot(id: jobID, state: .failed(.networkDown))
        engine.emit(.snapshot(QueueSnapshot(
            jobs: [failed], revision: 2, queueHalt: nil,
            hostRateSummary: [:], isOnline: true
        )))
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(model.alertCenter.items.count, 0)
        XCTAssertEqual(router.notifiedFailures.count, 0)
    }

    private func playlistState(_ index: Int, completed: Int, cancelledFrom: Int) -> JobState {
        if index < completed {
            return .completed
        }
        return index >= cancelledFrom ? .cancelled : .running
    }

    private func playlistSnapshot(
        _ ids: [UUID],
        completed: Int,
        group: PersistedPlaylistGroup,
        revision: UInt64,
        files: [URL] = [],
        cancelled: Int = 0
    ) -> QueueSnapshot {
        let jobs = ids.enumerated().map { index, id in
            AppModelTestHelpers.jobSnapshot(
                id: id,
                outputFiles: index < files.count ? [files[index]] : [],
                state: playlistState(index, completed: completed, cancelledFrom: ids.count - cancelled),
                playlistGroupID: group.id
            )
        }
        return QueueSnapshot(
            jobs: jobs, revision: revision, queueHalt: nil, hostRateSummary: [:], isOnline: true,
            playlistGroups: [PlaylistGroupSnapshot.rollup(from: jobs, registry: group)]
        )
    }

    private func finishPlaylist(
        count: Int,
        steps: [Int],
        revealSink: FakeRevealSink = FakeRevealSink(),
        files: [URL] = [],
        cancelled: Int = 0
    ) async throws -> AppModel {
        let engine = FakeEngine()
        let model = AppModelTestHelpers.makeModel(
            defaults: defaults, logDirectory: logDirectory, engine: engine, revealSink: revealSink
        )
        model.isAppActive = { true }
        let group = PersistedPlaylistGroup(
            id: UUID(), title: "Mix", sourceURL: "https://example.com/list", isCollapsed: false
        )
        let ids = (0 ..< count).map { _ in UUID() }
        model.startConsumerForTesting()
        for (revision, completed) in ([0] + steps).enumerated() {
            engine.emit(.snapshot(playlistSnapshot(
                ids, completed: completed, group: group, revision: UInt64(revision + 1), files: files,
                cancelled: completed > 0 ? cancelled : 0
            )))
            try await pollUntil { model.rowStore.groupSnapshots[group.id]?.completedCount == completed }
        }
        return model
    }

    func test_playlistChildCompletion_raisesNoOwnAlert() async throws {
        let model = try await finishPlaylist(count: 3, steps: [1, 2])

        XCTAssertEqual(model.alertCenter.items.map(\.text), [])
    }

    func test_hundredItemPlaylist_raisesOneAlert() async throws {
        let model = try await finishPlaylist(count: 100, steps: [50, 99, 100])

        XCTAssertEqual(model.alertCenter.items.map(\.text), ["Mix: 100 videos saved"])
        XCTAssertEqual(model.alertCenter.items.first?.actionTitle, "Reveal")
        XCTAssertEqual(model.alertCenter.items.first?.level, .healthy)
    }

    func test_playlistWithACancelledVideo_raisesOneAlertForTheSavedOnes() async throws {
        let model = try await finishPlaylist(count: 3, steps: [1, 2], cancelled: 1)

        XCTAssertEqual(model.alertCenter.items.map(\.text), ["Mix: 2 videos saved"])
    }

    func test_oneVideoPlaylist_isWordedInTheSingular() async throws {
        let model = try await finishPlaylist(count: 1, steps: [1])

        XCTAssertEqual(model.alertCenter.items.map(\.text), ["Mix: 1 video saved"])
    }

    func test_playlistReveal_showsEverySavedFile() async throws {
        let files = ["a.mp4", "b.mp4"].map { logDirectory.appendingPathComponent($0) }
        for file in files {
            try Data().write(to: file)
        }
        let sink = FakeRevealSink()
        let model = try await finishPlaylist(count: 2, steps: [2], revealSink: sink, files: files)

        await model.alertCenter.items.first?.action?()

        XCTAssertEqual(sink.revealed, files)
    }

    func test_revealOfMovedFiles_saysSo() async throws {
        let gone = logDirectory.appendingPathComponent("gone.mp4")
        let model = try await finishPlaylist(count: 1, steps: [1], files: [gone])
        var asked: [String] = []
        model.askWithoutWindow = { asked.append($0.title); return true }

        await model.alertCenter.items.first?.action?()

        XCTAssertEqual(asked, [AppModelDialogs.revealMissingConfirmation().title])
    }
}
