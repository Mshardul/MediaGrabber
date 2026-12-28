@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class MoveToApplicationsTests: XCTestCase {
    private var suiteName = ""
    private var defaults = UserDefaults.standard
    private var logDirectory: URL!
    private let engine = FakeEngine()

    override func setUp() async throws {
        suiteName = "mg.movetoapplications.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        logDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-movetoapplications-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: logDirectory, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        try FileManager.default.removeItem(at: logDirectory)
    }

    // The bundle never exists and the move itself is faked, so nothing reaches Applications.
    private func movingModel() -> AppModel {
        AppModelTestHelpers.makeModel(
            defaults: defaults,
            logDirectory: logDirectory,
            engine: engine,
            bundleURL: URL(fileURLWithPath: "/nonexistent/MediaGrabber.app")
        )
    }

    func test_moveToApplications_movesAndRelaunches() async {
        let model = movingModel()
        var asked: [String] = []
        var moved: [URL] = []
        var relaunched: [String] = []
        model.askWithoutWindow = { asked.append($0.title); return true }
        model.moveBundle = { source, _ in moved.append(source) }
        model.relaunchApp = { relaunched.append($0) }

        await model.run(.moveToApplications, for: .cannotUpdateHere)

        XCTAssertEqual(asked, [InstallLocation.moveTitle])
        XCTAssertEqual(moved.map(\.path), ["/nonexistent/MediaGrabber.app"])
        XCTAssertEqual(relaunched.count, 1)
    }

    func test_moveToApplications_failureSaysWhy() async {
        let model = movingModel()
        var asked: [String] = []
        var relaunched: [String] = []
        model.askWithoutWindow = { asked.append($0.title); return true }
        model.moveBundle = { _, _ in throw CocoaError(.fileWriteNoPermission) }
        model.relaunchApp = { relaunched.append($0) }

        await model.run(.moveToApplications, for: .cannotUpdateHere)

        XCTAssertEqual(asked, [InstallLocation.moveTitle, InstallLocation.moveFailedTitle])
        XCTAssertEqual(relaunched, [])
    }

    func test_moveToApplications_refusedQuitMovesNothing() async {
        engine.setHasActiveJobs(true)
        let model = movingModel()
        var asked: [String] = []
        var moved: [URL] = []
        var relaunched: [String] = []
        model.askWithoutWindow = { asked.append($0.title); return $0.title == InstallLocation.moveTitle }
        model.moveBundle = { source, _ in moved.append(source) }
        model.relaunchApp = { relaunched.append($0) }

        await model.run(.moveToApplications, for: .cannotUpdateHere)

        XCTAssertEqual(asked, [InstallLocation.moveTitle, QuitCoordinator.quitConfirmation().title])
        XCTAssertEqual(moved, [])
        XCTAssertEqual(relaunched, [])
    }

    func test_moveToApplications_quitIsAskedOnceAndBeforeTheMove() async {
        engine.setHasActiveJobs(true)
        let model = movingModel()
        var steps: [String] = []
        model.askWithoutWindow = { steps.append($0.title); return true }
        model.moveBundle = { _, _ in steps.append("move") }
        model.relaunchApp = { _ in steps.append("relaunch") }

        await model.run(.moveToApplications, for: .cannotUpdateHere)
        let quits = await model.quitCoordinator.requestTerminate()

        XCTAssertTrue(quits)
        XCTAssertEqual(
            steps,
            [InstallLocation.moveTitle, QuitCoordinator.quitConfirmation().title, "move", "relaunch"]
        )
    }

    func test_moveToApplications_failedMoveStillAsksBeforeALaterQuit() async {
        engine.setHasActiveJobs(true)
        let model = movingModel()
        var asked: [String] = []
        model.askWithoutWindow = { asked.append($0.title); return true }
        model.moveBundle = { _, _ in throw CocoaError(.fileWriteNoPermission) }

        await model.run(.moveToApplications, for: .cannotUpdateHere)
        asked = []
        _ = await model.quitCoordinator.requestTerminate()

        XCTAssertEqual(asked, [QuitCoordinator.quitConfirmation().title])
    }

    func test_moveToApplications_failedRelaunchStillAsksBeforeALaterQuit() async {
        engine.setHasActiveJobs(true)
        let model = movingModel()
        var asked: [String] = []
        model.askWithoutWindow = { asked.append($0.title); return true }
        model.moveBundle = { _, _ in }
        model.relaunchApp = { _ in throw CocoaError(.executableLoad) }

        await model.run(.moveToApplications, for: .cannotUpdateHere)
        asked = []
        _ = await model.quitCoordinator.requestTerminate()

        XCTAssertEqual(asked, [QuitCoordinator.quitConfirmation().title])
    }
}
