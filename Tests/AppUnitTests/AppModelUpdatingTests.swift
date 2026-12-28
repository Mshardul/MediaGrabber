import Foundation
@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class AppModelUpdatingTests: XCTestCase {
    private final class FakeAppUpdating: AppUpdating {
        private(set) var checks = 0
        private(set) var automaticChecks: [Bool] = []
        private(set) var silentChecks = 0
        var onVersionFound: (@MainActor (String?) -> Void)?
        var onCheckFailed: (@MainActor (String) -> Void)?

        func checkSilently() {
            silentChecks += 1
        }

        func start(automaticChecks _: Bool) {}

        func setAutomaticChecks(_ enabled: Bool) {
            automaticChecks.append(enabled)
        }

        func checkForUpdates() {
            checks += 1
        }
    }

    private var suiteName = ""
    private var defaults = UserDefaults.standard
    private var logDirectory: URL!

    override func setUp() async throws {
        suiteName = "mg.updating.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        logDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-updating-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: logDirectory, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: logDirectory)
    }

    private func makeModel(bundlePath: String, updater: FakeAppUpdating) -> AppModel {
        AppModelTestHelpers.makeModel(
            defaults: defaults,
            logDirectory: logDirectory,
            appUpdating: updater,
            bundleURL: URL(fileURLWithPath: bundlePath),
            locations: AppLocations(home: URL(fileURLWithPath: "/Users/ada", isDirectory: true))
        )
    }

    func test_checkForUpdates_fromApplications_asksTheUpdater() {
        let updater = FakeAppUpdating()
        makeModel(bundlePath: "/Applications/MediaGrabber.app", updater: updater).checkForUpdates()
        XCTAssertEqual(updater.checks, 1)
    }

    func test_checkForUpdates_fromDownloads_neverAsksTheUpdater() {
        let updater = FakeAppUpdating()
        let model = makeModel(bundlePath: "/Users/ada/Downloads/MediaGrabber.app", updater: updater)
        model.checkForUpdates()
        XCTAssertEqual(updater.checks, 0)
        XCTAssertFalse(model.canReplaceItself)
    }

    func test_automaticChecksToggle_reachesTheUpdater() {
        let updater = FakeAppUpdating()
        let model = makeModel(bundlePath: "/Applications/MediaGrabber.app", updater: updater)
        model.setAutomaticUpdateChecks(false)
        model.setAutomaticUpdateChecks(true)
        XCTAssertEqual(updater.automaticChecks, [false, true])
    }

    func test_resetAllSettings_reachesTheUpdater() async {
        let updater = FakeAppUpdating()
        let model = makeModel(bundlePath: "/Applications/MediaGrabber.app", updater: updater)
        model.prefs.autoCheckAppUpdates = false
        await model.resetAllSettings()
        XCTAssertEqual(updater.automaticChecks, [true])
    }

    func test_foundVersion_reachesTheModel_andNoUpdateClearsIt() {
        let updater = FakeAppUpdating()
        let model = makeModel(bundlePath: "/Applications/MediaGrabber.app", updater: updater)
        model.startUpdater()
        updater.onVersionFound?("1.4")
        XCTAssertEqual(model.availableUpdateVersion, "1.4")
        updater.onVersionFound?(nil)
        XCTAssertNil(model.availableUpdateVersion)
    }

    func test_start_checksSilentlyOnlyWithAutomaticChecksOn() {
        let updater = FakeAppUpdating()
        let model = makeModel(bundlePath: "/Applications/MediaGrabber.app", updater: updater)
        model.checkForNewVersionAtLaunch()
        XCTAssertEqual(updater.silentChecks, 1)
        model.prefs.autoCheckAppUpdates = false
        model.checkForNewVersionAtLaunch()
        XCTAssertEqual(updater.silentChecks, 1)
    }

    func test_manualCheck_neverChecksSilentlyFirst() {
        let updater = FakeAppUpdating()
        let model = makeModel(bundlePath: "/Applications/MediaGrabber.app", updater: updater)
        model.checkForUpdates()
        XCTAssertEqual(updater.checks, 1)
        XCTAssertEqual(updater.silentChecks, 0)
    }

    func test_updateWindow_isAskedForAtMostOnceADay() {
        let now = Date()
        XCTAssertTrue(UpdatePromptGate.isDue(last: nil, now: now))
        XCTAssertFalse(UpdatePromptGate.isDue(last: now.addingTimeInterval(-3600), now: now))
        XCTAssertTrue(UpdatePromptGate.isDue(last: now.addingTimeInterval(-UpdatePromptGate.interval), now: now))
    }

    func test_cannotReplaceItself_neverChecksSilently() {
        let updater = FakeAppUpdating()
        makeModel(bundlePath: "/Users/ada/Downloads/MediaGrabber.app", updater: updater).checkForNewVersionAtLaunch()
        XCTAssertEqual(updater.silentChecks, 0)
    }

    func test_blockedMessage_tellsThePersonToMoveTheApp() {
        XCTAssertTrue(InstallLocation.updateBlockedMessage.contains("Applications"))
    }
}
