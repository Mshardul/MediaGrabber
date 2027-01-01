@testable import GrabberKit
import TestSupport
import XCTest

final class DownloadEngineProgressTests: XCTestCase {
    private typealias Fix = EngineFixture

    private struct Running {
        let engine: DownloadEngine
        let collector: EventCollector
        let id: UUID

        var publishedFractions: [Double] {
            collector.all.compactMap { event in
                guard case let .progress(delta, _) = event else { return nil }
                return delta[id]?.fraction
            }
        }
    }

    func test_progressLinesWithinHalfASecondPublishOnce() async throws {
        let clock = FakeClock()
        let running = await start(["10", "25", "60"], clock: clock)
        try await waitUntil { await running.engine.jobs.first?.progress?.fraction == 0.6 }
        XCTAssertEqual(running.publishedFractions, [0.1])

        clock.advance(by: .seconds(1))
        try await waitUntil { running.publishedFractions.count > 1 }

        XCTAssertEqual(running.publishedFractions, [0.1, 0.6])
        await running.engine.cancel(running.id)
    }

    func test_stateChangeIsNotHeldBack() async throws {
        let running = await start(["10", "25"], clock: FakeClock())
        try await waitUntil { await running.engine.jobs.first?.progress?.fraction == 0.25 }

        await running.engine.cancel(running.id)

        let cancelled = await running.collector.waitForState(running.id) { $0 == .cancelled }
        XCTAssertTrue(cancelled)
    }

    func test_finishedJobSendsNoLateProgress() async throws {
        let clock = FakeClock()
        let running = await start(["10", "25"], clock: clock)
        try await waitUntil { await running.engine.jobs.first?.progress?.fraction == 0.25 }
        await running.engine.cancel(running.id)

        clock.advance(by: .seconds(1))
        try await Task.sleep(for: .milliseconds(100))

        XCTAssertEqual(running.publishedFractions, [0.1])
    }

    private func start(_ percents: [String], clock: FakeClock) async -> Running {
        let runner = FakeProcessRunner()
        runner.script(
            .init(lines: percents.map { Fix.progressLine($0) }, staysRunning: true),
            forPathEndingIn: "yt-dlp"
        )
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        let engine = Fix.engine(runner: runner, probe: probe, clock: clock)
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request())
        return Running(engine: engine, collector: collector, id: id)
    }

    private func waitUntil(_ condition: () async -> Bool) async throws {
        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline {
            if await condition() {
                return
            }
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("condition not met in time")
    }
}
