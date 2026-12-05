@testable import GrabberKit
import TestSupport
import XCTest

final class YtDlpLocatorTests: XCTestCase {
    private let bundled = URL(fileURLWithPath: "/bundle/Tools/yt-dlp")

    private func tools() -> ManagedTools {
        ManagedTools(
            resourceRoot: URL(fileURLWithPath: "/bundle"),
            supportRoot: URL(fileURLWithPath: "/support"),
            isExecutable: { _ in true }
        )
    }

    func testPointsAtTheBundledCopyWithoutRunningAnything() {
        let runner = FakeProcessRunner()
        let locator = YtDlpLocator(tools: tools(), runner: runner)
        XCTAssertEqual(locator.url, bundled)
        XCTAssertTrue(runner.launches.isEmpty)
    }

    func testInstalledVersionReadsTheBundledCopy() async {
        let runner = FakeProcessRunner()
        runner.script(.stdout("2025.06.01"), forExactPath: bundled.path)
        let locator = YtDlpLocator(tools: tools(), runner: runner)
        let version = await locator.installedVersion()
        XCTAssertEqual(version, "2025.06.01")
    }

    func testInstalledVersionGivesUpAfterTimeout() async {
        let runner = FakeProcessRunner()
        runner.script(.stdout("2025.06.01"), forExactPath: bundled.path)
        runner.perRunDelay = .seconds(30)
        let locator = YtDlpLocator(tools: tools(), runner: runner, timeout: .milliseconds(50))
        let started = Date()
        let version = await locator.installedVersion()
        XCTAssertNil(version)
        XCTAssertLessThan(Date().timeIntervalSince(started), 5)
    }

    func testFixedLocatorKeepsItsURL() {
        XCTAssertEqual(YtDlpLocator.fixed(bundled).url, bundled)
    }
}
