@testable import GrabberKit
import TestSupport
import XCTest

final class EngineFinishingTests: XCTestCase {
    private typealias Fix = EngineFixture

    private let finishing = FakeProcessRunner.Script(lines: [.stdout("MGPOST|")], staysRunning: true)

    private func probe() -> FakeMetadataProbe {
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        return probe
    }

    private func job(_ collector: EventCollector, _ id: UUID) -> JobSnapshot? {
        collector.latestSnapshot()?.jobs.first { $0.id == id }
    }

    private func waitForFinishing(_ collector: EventCollector, _ id: UUID) async {
        let seen = await collector.waitForState(id) { _ in self.job(collector, id)?.isFinishing == true }
        XCTAssertTrue(seen, "job never reported finishing")
    }

    func test_aFinishingJobCannotBePaused() async {
        let runner = FakeProcessRunner()
        runner.script(finishing, forPathEndingIn: "yt-dlp")
        let engine = Fix.engine(runner: runner, probe: probe())
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request())
        await waitForFinishing(collector, id)

        XCTAssertEqual(job(collector, id)?.availableActions.contains(.pause), false)
        await engine.pause(id)

        let state = await engine.currentSnapshot().jobs.first?.state
        XCTAssertEqual(state, .running)
        await engine.cancel(id)
    }

    func test_networkLossLeavesAFinishingJob() async {
        let runner = FakeProcessRunner()
        runner.script(finishing, forPathEndingIn: "yt-dlp")
        let engine = Fix.engine(runner: runner, probe: probe())
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request())
        await waitForFinishing(collector, id)

        await engine.applyNetworkChange(false)

        let state = await engine.currentSnapshot().jobs.first?.state
        XCTAssertEqual(state, .running)
        XCTAssertEqual(runner.cancelledCount, 0)
        await engine.cancel(id)
    }

    func test_forceStartDoesNotEvictAFinishingJob() async {
        let runner = FakeProcessRunner()
        runner.script(finishing, forPathEndingIn: "yt-dlp")
        let engine = Fix.engine(runner: runner, probe: probe(), cap: 1)
        let collector = EventCollector(engine.events)
        let first = await submitJob(engine, Fix.request(url: "https://example.com/1"))
        await waitForFinishing(collector, first)
        // Already checked, so it waits in the queue with no link check to race Force start.
        guard case let .success(meta) = FakeMetadataProbe.success(title: "Clip"),
              case let .queued(second) = await engine.submit(
                  Fix.request(url: "https://example.com/2"), force: false, prefetchedMetadata: meta
              )
        else { return XCTFail("expected a queued job") }
        await expectState(collector, second) { $0 == .queued }

        let evicts = await engine.willForceStartEvict(second)
        await engine.forceStart(second)

        XCTAssertFalse(evicts)
        let states = await engine.currentSnapshot().jobs.map(\.state)
        XCTAssertEqual(states, [.running, .running])
        XCTAssertEqual(runner.cancelledCount, 0)
        await engine.shutdown()
    }

    func test_resumeWaitsForTheCancelledRun() async {
        let runner = FakeProcessRunner()
        runner.script(.init(staysRunning: true), forPathEndingIn: "yt-dlp")
        runner.stopDelay = .milliseconds(500)
        let engine = Fix.engine(runner: runner, probe: probe())
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request())
        await waitForLaunches(runner, 1)

        await engine.pause(id)
        await engine.resume(id)
        try? await Task.sleep(for: .milliseconds(150))

        XCTAssertEqual(runner.launches.count, 1, "a second copy started while the first was stopping")
        await waitForLaunches(runner, 2)
        XCTAssertEqual(runner.launches.count, 2)
        await expectState(collector, id) { $0 == .running }
        await engine.cancel(id)
    }

    func test_cancelWhileVerifyingCancels() async {
        let folder = Fix.scratchDestFolder()
        let file = folder.appendingPathComponent("Clip.mp4")
        FileManager.default.createFile(atPath: file.path, contents: Data("x".utf8))
        let runner = FakeProcessRunner()
        runner.script(
            .init(lines: [.stdout("[download] Destination: \(file.path)")]), forPathEndingIn: "yt-dlp"
        )
        runner.script(.init(staysRunning: true), forPathEndingIn: "ffprobe")
        let engine = Fix.engine(
            runner: runner, probe: probe(), ffprobeURL: URL(fileURLWithPath: "/sentinel/ffprobe")
        )
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request(destFolder: folder))
        await waitForLaunches(runner, 2)

        await engine.cancel(id)

        await expectState(collector, id) { $0 == .cancelled }
    }
}
