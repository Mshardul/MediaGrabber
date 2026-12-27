@testable import MediaGrabber
import XCTest

@MainActor
final class AppRelauncherTests: XCTestCase {
    func test_relaunch_startsAWaiterBeforeTerminating() throws {
        var events: [String] = []
        let spy = SpyProcessLauncher { events.append("launch") }
        let relauncher = AppRelauncher(launcher: spy, processID: 4242) { events.append("terminate") }

        try relauncher.relaunch(bundlePath: "/Applications/MediaGrabber.app", extraArguments: ["-MGForceOnboarding"])

        XCTAssertEqual(events, ["launch", "terminate"])
        XCTAssertEqual(spy.pid, 4242)
        XCTAssertEqual(spy.bundlePath, "/Applications/MediaGrabber.app")
        XCTAssertEqual(spy.arguments, ["-MGForceOnboarding"])
    }

    func test_relaunch_staysOpenWhenTheWaiterCannotStart() {
        var terminated = false
        let spy = SpyProcessLauncher { throw CocoaError(.fileNoSuchFile) }
        let relauncher = AppRelauncher(launcher: spy, processID: 4242) { terminated = true }

        XCTAssertThrowsError(try relauncher.relaunch(bundlePath: "/Applications/MediaGrabber.app"))
        XCTAssertFalse(terminated)
    }
}

final class SpyProcessLauncher: RelaunchProcessLaunching {
    private let onLaunch: () throws -> Void
    private(set) var pid: Int32 = 0
    private(set) var bundlePath = ""
    private(set) var arguments: [String] = []

    init(onLaunch: @escaping () throws -> Void) {
        self.onLaunch = onLaunch
    }

    func launchAfterExit(of pid: Int32, bundlePath: String, arguments: [String]) throws {
        self.pid = pid
        self.bundlePath = bundlePath
        self.arguments = arguments
        try onLaunch()
    }
}
