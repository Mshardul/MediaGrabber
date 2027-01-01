@testable import GrabberKit
import TestSupport
import XCTest

@MainActor
final class OnboardingInstallerTests: XCTestCase {
    func test_toolsMissing_blocksWithoutRunningTheTest() async {
        let probed = LockedBox<[URL]>([])
        let installer = OnboardingInstaller(
            log: LogWriter(directory: TestLocations.make().logs),
            probe: FakeEnvironmentProbe(.with()),
            makeCanaryProbe: { url in
                probed.mutate { $0.append(url) }
                return FakeMetadataProbe()
            }
        )
        await installer.check()
        XCTAssertFalse(installer.canProceedToHome)
        XCTAssertEqual(installer.steps[.testRun], .pending)
        XCTAssertTrue(probed.read { $0 }.isEmpty)
    }

    func test_canaryFailure_marksTheCheckFailed() async {
        let installer = OnboardingInstaller(
            log: LogWriter(directory: TestLocations.make().logs),
            probe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
            makeCanaryProbe: { _ in FakeMetadataProbe(default: .failure(.network)) }
        )
        await installer.check()
        guard case .failed = installer.steps[.testRun] else {
            return XCTFail("expected the check to fail")
        }
    }

    func test_check_readyTools_marksTheCheckDoneWithoutInstalling() async {
        let probed = LockedBox<[URL]>([])
        let probe = FakeMetadataProbe(default: FakeMetadataProbe.success(title: "ok"))
        let installer = OnboardingInstaller(
            log: LogWriter(directory: TestLocations.make().logs),
            probe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
            makeCanaryProbe: { url in
                probed.mutate { $0.append(url) }
                return probe
            }
        )
        await installer.check()
        XCTAssertEqual(installer.steps, [.testRun: .done])
        XCTAssertTrue(installer.canProceedToHome)
        XCTAssertEqual(probed.read { $0.map(\.lastPathComponent) }, ["yt-dlp"])
        XCTAssertEqual(probe.probedURLs.last, CanaryProbe.url)
    }

    func test_checkOutcomes_areReportedWhenTheCheckFinishes() async {
        var outcomes: [Bool] = []
        let passing = OnboardingInstaller(
            log: LogWriter(directory: TestLocations.make().logs),
            probe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
            makeCanaryProbe: { _ in FakeMetadataProbe(default: FakeMetadataProbe.success(title: "ok")) },
            onCheckFinished: { outcomes.append($0) }
        )
        await passing.check()
        let failing = OnboardingInstaller(
            log: LogWriter(directory: TestLocations.make().logs),
            probe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
            makeCanaryProbe: { _ in FakeMetadataProbe(default: .failure(.network)) },
            onCheckFinished: { outcomes.append($0) }
        )
        await failing.check()
        XCTAssertEqual(outcomes, [true, false])
    }

    func test_failedTestRun_isLogged() async throws {
        let directory = TestLocations.make().logs
        let runner = FakeProcessRunner()
        runner.script(.stderr("ERROR: Unable to download webpage", exitCode: 1), forPathEndingIn: "yt-dlp")
        let installer = OnboardingInstaller(
            log: LogWriter(directory: directory),
            probe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
            runner: runner
        )
        await installer.check()
        let log = try String(contentsOf: directory.appendingPathComponent("app.log"), encoding: .utf8)
        XCTAssertTrue(log.contains("probe.process"), log)
        XCTAssertTrue(log.contains("Unable to download webpage"), log)
    }
}
