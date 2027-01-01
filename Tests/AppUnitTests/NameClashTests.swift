@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class NameClashTests: XCTestCase {
    private let engine = FakeEngine()
    private let router = FakeNotificationRouter()

    private func model() throws -> AppModel {
        let model = try AppModelTestHelpers.makeModel(
            defaults: XCTUnwrap(UserDefaults(suiteName: UUID().uuidString)),
            logDirectory: TestLocations.make().jobLogs,
            engine: engine,
            notificationRouter: router
        )
        model.isAppActive = { true }
        return model
    }

    private func job(
        _ id: UUID, state: JobState, clash: String? = "Clip.mp4", actions: Set<RowAction> = []
    ) -> JobSnapshot {
        JobSnapshot(
            id: id, url: "https://example.com/v", rateHost: RateHost(urlString: "https://example.com/v"),
            title: "Clip", state: state, progress: nil, kind: .video(maxHeight: 1080), durationSeconds: 10,
            extractor: "youtube", addedAt: .now, finishedAt: nil, destFolder: URL(fileURLWithPath: "/tmp"),
            outputFiles: [], sizeBytes: nil, actualQuality: nil, attempt: 0, cooldownUntil: nil,
            playerClientUsed: nil, playlistGroupID: nil, integrityVerdict: nil, availableActions: actions,
            nameClash: clash
        )
    }

    private func show(_ model: AppModel, _ jobs: [JobSnapshot]) {
        let snapshot = QueueSnapshot(jobs: jobs, revision: 1, queueHalt: nil, hostRateSummary: [:], isOnline: true)
        model.rowStore.apply(.snapshot(snapshot), maxAutoRetries: 1)
        model.handleJobTransitions(snapshot, previousStates: [:], previousGroups: [])
    }

    func test_aRunningClashIsAskedAndAnswered() async throws {
        let model = try model()
        let id = UUID()
        show(model, [job(id, state: .running)])

        XCTAssertEqual(model.nameClash?.fileName, "Clip.mp4")
        XCTAssertTrue(model.isQuestionPresented)
        await model.answerNameClash(.keepBoth)

        XCTAssertNil(model.nameClash)
        XCTAssertEqual(engine.box.read { $0.nameChoices }, [NameAnswer(id: id, choice: .keepBoth)])
    }

    func test_laterIsNotAskedAgainUntilChosen() async throws {
        let model = try model()
        let id = UUID()
        show(model, [job(id, state: .running)])
        await model.answerNameClash(nil)
        show(model, [job(id, state: .running)])

        XCTAssertNil(model.nameClash)
        XCTAssertTrue(engine.box.read { $0.nameChoices.isEmpty })

        model.chooseName(id)
        XCTAssertEqual(model.nameClash?.jobID, id)
    }

    func test_theQuestionIsWithdrawnWithItsJob() throws {
        let model = try model()
        let id = UUID()
        show(model, [job(id, state: .running)])

        show(model, [job(id, state: .cancelled, clash: nil)])

        XCTAssertNil(model.nameClash)
    }

    func test_aWaitingJobIsNotAskedByItself() throws {
        let model = try model()
        show(model, [job(UUID(), state: .awaitingNameChoice)])

        XCTAssertNil(model.nameClash)
    }

    func test_dialogWording() {
        let trashed = NameClashPrompt(jobID: UUID(), fileName: "Clip.mp4", hasTrash: true)
        let deleted = NameClashPrompt(jobID: UUID(), fileName: "Clip.mp4", hasTrash: false)

        XCTAssertEqual(NameClashDialog.title, "A file with this name is already here")
        XCTAssertEqual(trashed.message, "Replace moves “Clip.mp4” to the Trash.")
        XCTAssertEqual(deleted.message, "Replace deletes “Clip.mp4”.")
    }

    func test_longFileNameIsShortenedKeepingStartAndExtension() {
        let name = "Start " + String(repeating: "x", count: 80) + ".mp4"

        let shortened = NameClashPrompt.shortened(name)

        XCTAssertEqual(shortened.count, NameClashPrompt.longestName)
        XCTAssertTrue(shortened.hasPrefix("Start "))
        XCTAssertTrue(shortened.hasSuffix("….mp4"))
    }

    func test_removingAWaitingJobAsksEvenWithDontAskAgain() async throws {
        let model = try model()
        let id = UUID()
        var asked: [ConfirmationRequest] = []
        model.askWithoutWindow = { request in
            asked.append(request)
            return false
        }
        model.suppression.setSuppressed("remove-download")
        show(model, [job(id, state: .awaitingNameChoice)])

        await model.handleRowAction(id, action: .remove)

        XCTAssertEqual(asked.map(\.title), ["Delete this download?"])
    }

    func test_removingOneWaitingJobFromTheSelectionSaysItIsDeleted() async throws {
        let model = try model()
        let id = UUID()
        var asked: [ConfirmationRequest] = []
        model.askWithoutWindow = { request in
            asked.append(request)
            return false
        }
        show(model, [job(id, state: .awaitingNameChoice, actions: [.chooseName, .remove])])
        model.rowStore.selectedJobIDs = [id]

        await model.handleBatchAction(.remove)

        XCTAssertEqual(asked.map(\.title), ["Delete this download?"])
    }

    func test_waitingInTheBackgroundSendsOneNotification() async throws {
        let model = try model()
        model.isAppActive = { false }
        let id = UUID()
        let waiting = QueueSnapshot(
            jobs: [job(id, state: .awaitingNameChoice)], revision: 1, queueHalt: nil, hostRateSummary: [:],
            isOnline: true
        )

        model.handleJobTransitions(waiting, previousStates: [id: .running], previousGroups: [])
        model.handleJobTransitions(waiting, previousStates: [id: .awaitingNameChoice], previousGroups: [])
        for _ in 0 ..< 100 where router.choiceNotifications == 0 {
            try? await Task.sleep(for: .milliseconds(10))
        }

        XCTAssertEqual(router.choiceNotifications, 1)
    }

    func test_waitingDeleteWordingIsNeverSilenced() {
        let one = AppModelDialogs.deleteWaitingConfirmation()
        let batch = AppModelDialogs.removeConfirmation(count: 3, waiting: 1)
        let uninstall = AppModelDialogs.uninstallConfirmation(unfinished: 2, waiting: 1)

        XCTAssertEqual(one.title, "Delete this download?")
        XCTAssertEqual(one.message, "You'll lose this new video. It still needs a name.")
        XCTAssertEqual([one.cancelTitle, one.confirmTitle], ["Keep", "Delete"])
        XCTAssertNil(one.suppressionKey)
        XCTAssertEqual(batch.message, "You'll lose 1 new video that still needs a name.")
        XCTAssertNil(batch.suppressionKey)
        XCTAssertEqual(uninstall.message, batch.message)
    }
}
