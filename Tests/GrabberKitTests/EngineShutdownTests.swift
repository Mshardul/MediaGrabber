@testable import GrabberKit
import TestSupport
import XCTest

final class EngineShutdownTests: XCTestCase {
    private typealias Fix = EngineFixture

    func test_shutdown_leavesARunningJobRunning() async {
        let runner = FakeProcessRunner()
        runner.perLineDelay = .milliseconds(500)
        runner.script(
            FakeProcessRunner.Script(lines: [Fix.progressLine("10"), Fix.progressLine("50")], exitCode: 0),
            forPathEndingIn: "yt-dlp"
        )
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        let engine = Fix.engine(runner: runner, probe: probe)
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request())
        _ = await collector.waitForState(id) { $0 == .running }

        await engine.shutdown()

        let state = await engine.currentSnapshot().jobs.first { $0.id == id }?.state
        XCTAssertEqual(state, .running)
    }

    func test_shutdown_leavesACheckingJobUnfailed() async {
        let probe = FakeMetadataProbe()
        probe.perProbeDelay = .seconds(5)
        let engine = Fix.engine(runner: FakeProcessRunner(), probe: probe)
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request())
        _ = await collector.waitForState(id) { $0 == .probing }

        await engine.shutdown()

        let state = await engine.currentSnapshot().jobs.first { $0.id == id }?.state
        XCTAssertEqual(state, .probing)
    }
}
