@testable import GrabberKit
import TestSupport
import XCTest

final class EngineRelaunchTests: XCTestCase {
    private typealias Fix = EngineFixture

    func test_pauseAndResumeBeforeTheFirstRunBegins_runsTheDownloadOnce() async {
        let runner = FakeProcessRunner()
        runner.perRunDelay = .seconds(30)
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        let engine = Fix.engine(runner: runner, probe: probe, cap: 0)
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request())
        _ = await collector.waitForState(id) { _ in probe.probedURLs.count == 1 }
        await expectState(collector, id) { $0 == .queued }

        await startPauseResume(engine, id)
        _ = await collector.waitForState(id) { _ in !runner.launches.isEmpty }
        try? await Task.sleep(for: .milliseconds(100))

        let snapshot = await engine.currentSnapshot()
        XCTAssertEqual(snapshot.jobs.first { $0.id == id }?.state, .running)
        XCTAssertEqual(runner.launches.count, 1)
        await engine.shutdown()
    }
}

// One actor turn, so the first run cannot begin before the second replaces it.
private func startPauseResume(_ engine: isolated DownloadEngine, _ id: UUID) async {
    engine.setCap(1)
    await engine.pause(id)
    await engine.resume(id)
}
