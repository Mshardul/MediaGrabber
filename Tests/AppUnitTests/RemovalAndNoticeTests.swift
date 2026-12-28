@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class RemovalAndNoticeTests: XCTestCase {
    private var directory: URL!

    override func setUp() async throws {
        directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-notices-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private func makeModel() -> AppModel {
        AppModelTestHelpers.makeModel(defaults: TestLocations.settings(), logDirectory: directory)
    }

    private func makePersistence(in folder: URL) -> Persistence {
        Persistence(dir: folder, log: LogWriter(directory: directory.appendingPathComponent("logs")))
    }

    func test_bulkRemovalCannotBeSilenced() {
        XCTAssertNil(AppModelDialogs.removeConfirmation(count: 2).suppressionKey)
        XCTAssertNotNil(AppModelDialogs.removeConfirmation(count: 1).suppressionKey)
    }

    func test_resetBringsSilencedQuestionsBack() {
        let store = UserDefaultsSuppressionStore(defaults: TestLocations.settings())
        store.setSuppressed("remove-download")
        store.reset()
        XCTAssertFalse(store.isSuppressed("remove-download"))
    }

    func test_aWarningThatStaysIsNotDismissedByTime() async throws {
        let center = AlertCenter(autoDismissDelay: .milliseconds(1))
        center.enqueue(AlertItem(level: .problem, text: "stays", staysUntilClosed: true))
        center.enqueue(AlertItem(level: .healthy, text: "goes"))
        try await pollUntil { center.items.map(\.text) == ["stays"] }
    }

    func test_refusedRowMoveIsATimedWarning() async {
        let model = makeModel()

        await model.handleRowReorder(from: 0, to: 1)

        XCTAssertEqual(model.alertCenter.items.map(\.level), [.warning])
        XCTAssertEqual(model.alertCenter.items.first?.staysUntilClosed, false)
    }

    func test_saveFailureIsAProblemThatStays() async throws {
        let model = makeModel()
        let blocker = directory.appendingPathComponent("blocker")
        try Data("x".utf8).write(to: blocker)
        let persistence = makePersistence(in: blocker.appendingPathComponent("sub"))
        MediaGrabberApp.showSaveFailures(of: persistence, in: model)

        persistence.saveColumns(.default)
        await persistence.flushNow()

        try await pollUntil { !model.alertCenter.items.isEmpty }
        XCTAssertEqual(model.alertCenter.items.map(\.level), [.problem])
        XCTAssertEqual(model.alertCenter.items.first?.staysUntilClosed, true)
    }

    func test_unreadableListIsAProblemThatStays() async throws {
        let model = makeModel()
        try Data("{ not json".utf8).write(to: directory.appendingPathComponent("queue.json"))
        let persistence = makePersistence(in: directory)
        MediaGrabberApp.showLoadFailures(of: persistence, in: model)

        _ = persistence.loadQueue()

        try await pollUntil { !model.alertCenter.items.isEmpty }
        XCTAssertEqual(model.alertCenter.items.map(\.level), [.problem])
        XCTAssertEqual(model.alertCenter.items.first?.staysUntilClosed, true)
    }

    func test_anUnsavableListShowsAStorageChip() {
        let health = HealthController()
        health.listCannotBeSaved(file: URL(fileURLWithPath: "/tmp/queue.json"), now: .now)
        XCTAssertEqual(health.issues(in: .storage).map(\.id), [.listNotSaved])
    }
}
