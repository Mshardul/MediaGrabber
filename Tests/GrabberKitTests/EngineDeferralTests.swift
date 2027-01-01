@testable import GrabberKit
import TestSupport
import XCTest

final class EngineDeferralTests: XCTestCase {
    private typealias Fix = EngineFixture

    private func engine(
        clock: FakeClock,
        runner: FakeProcessRunner,
        probe: FakeMetadataProbe,
        cap: Int = 1
    ) -> DownloadEngine {
        DownloadEngine(
            dependencies: EngineDependencies(
                runner: runner,
                probe: probe,
                envProbe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
                clock: clock,
                ytDlp: .fixed(Fix.ytDlp),
                jobLogDir: Fix.scratchLogDir(),
                cookieBrowsers: TestLocations.make().browsers,
                locations: TestLocations.make(),
                debugFlags: EngineDebugFlags(concurrencyCapOverride: cap),
                ffprobeURL: Fix.ffprobe,
                ffprobeIsExecutable: { _ in true }
            ),
            preferences: Preferences(
                defaults: UserDefaults(suiteName: UUID().uuidString)!,
                downloadsFolder: TestLocations.make().downloads
            )
        )
    }

    // A blocker that occupies the single slot plus a deferral target that stays .queued; returns (blockerID, targetID).
    private func blockedTarget(
        _ engine: DownloadEngine,
        _ collector: EventCollector,
        _ probe: FakeMetadataProbe
    ) async -> (UUID, UUID) {
        let blocker = await submitJob(engine, Fix.request(url: "https://archive.org/details/block"))
        _ = await collector.waitForState(blocker) { $0 == .running }
        let target = await submitJob(engine, Fix.request(url: "https://archive.org/details/target"))
        _ = await collector.waitForState(target) { _ in probe.probedURLs.count == 2 }
        _ = await collector.waitForState(target) { $0 == .queued }
        return (blocker, target)
    }

    private func heldRunner() -> FakeProcessRunner {
        let runner = FakeProcessRunner()
        runner.perRunDelay = .seconds(30)
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        return runner
    }

    private func probedJob(_ probe: FakeMetadataProbe) {
        probe.result(FakeMetadataProbe.success(title: "Clip"))
    }

    // Sleeps as the real clock does, waking at once when cancelled, and counts each timer armed.
    private final class CountingClock: Clock {
        let timers = LockedBox(0)
        var now: Date {
            Date(timeIntervalSince1970: 0)
        }

        func sleep(until deadline: Date) async {
            timers.mutate { $0 += 1 }
            try? await Task.sleep(for: .seconds(deadline.timeIntervalSince(now)))
        }
    }

    func test_aReplacedTimerDoesNotArmAnother() async {
        let clock = CountingClock()
        let engine = DownloadEngine(
            dependencies: EngineDependencies(
                runner: FakeProcessRunner(),
                probe: FakeMetadataProbe(),
                envProbe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
                clock: clock,
                ytDlp: .fixed(Fix.ytDlp),
                jobLogDir: Fix.scratchLogDir(),
                cookieBrowsers: TestLocations.make().browsers,
                locations: TestLocations.make()
            ),
            preferences: Preferences(
                defaults: UserDefaults(suiteName: UUID().uuidString)!,
                downloadsFolder: TestLocations.make().downloads
            )
        )

        await engine.deferStartForTest(UUID(), until: Date(timeIntervalSince1970: 60))
        await engine.deferStartForTest(UUID(), until: Date(timeIntervalSince1970: 90))
        try? await Task.sleep(for: .milliseconds(100))

        XCTAssertLessThanOrEqual(clock.timers.read { $0 }, 2)
        await engine.shutdown()
    }

    func test_deferredJobStartsOnlyAfterDeadline() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = heldRunner()
        let probe = FakeMetadataProbe()
        probedJob(probe)
        let engine = engine(clock: clock, runner: runner, probe: probe)
        let collector = EventCollector(engine.events)

        let (blocker, target) = await blockedTarget(engine, collector, probe)
        await engine.deferStartForTest(target, until: Date(timeIntervalSince1970: 10))
        await engine.cancel(blocker)
        _ = await collector.waitForState(blocker) { $0 == .cancelled }

        try? await Task.sleep(for: .milliseconds(20))
        XCTAssertEqual(collector.latestSnapshot()?.jobs.first { $0.id == target }?.state, .queued)

        clock.advance(by: .seconds(10))
        await expectState(collector, target) { $0 == .running }
    }

    func test_earliestDeadlineWakesFirst() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = heldRunner()
        let probe = FakeMetadataProbe()
        probedJob(probe)
        let engine = engine(clock: clock, runner: runner, probe: probe, cap: 0)
        let collector = EventCollector(engine.events)

        let near = await submitJob(engine, Fix.request(url: "https://archive.org/details/1"))
        let far = await submitJob(engine, Fix.request(url: "https://archive.org/details/2"))
        _ = await collector.waitForState(near) { _ in probe.probedURLs.count == 2 }
        _ = await collector.waitForState(near) { $0 == .queued }
        _ = await collector.waitForState(far) { $0 == .queued }

        await engine.deferStartForTest(near, until: Date(timeIntervalSince1970: 5))
        await engine.deferStartForTest(far, until: Date(timeIntervalSince1970: 20))
        await engine.setCap(3)

        clock.advance(by: .seconds(5))
        await expectState(collector, near) { $0 == .running }
        XCTAssertEqual(collector.latestSnapshot()?.jobs.first { $0.id == far }?.state, .queued)
    }

    func test_nearerDeadlineReArms() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = heldRunner()
        let probe = FakeMetadataProbe()
        probedJob(probe)
        let engine = engine(clock: clock, runner: runner, probe: probe)
        let collector = EventCollector(engine.events)

        let (blocker, target) = await blockedTarget(engine, collector, probe)
        await engine.deferStartForTest(target, until: Date(timeIntervalSince1970: 100))
        await engine.deferStartForTest(target, until: Date(timeIntervalSince1970: 5))
        await engine.cancel(blocker)

        clock.advance(by: .seconds(5))
        await expectState(collector, target) { $0 == .running }
    }

    func test_emptiedListSuspendsTask() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = heldRunner()
        let probe = FakeMetadataProbe()
        probedJob(probe)
        let engine = engine(clock: clock, runner: runner, probe: probe)
        let collector = EventCollector(engine.events)

        let (blocker, target) = await blockedTarget(engine, collector, probe)
        await engine.deferStartForTest(target, until: Date(timeIntervalSince1970: 5))
        await engine.cancel(blocker)
        clock.advance(by: .seconds(5))
        await expectState(collector, target) { $0 == .running }

        let revBefore = collector.revisions().count
        clock.advance(by: .seconds(100))
        try? await Task.sleep(for: .milliseconds(20))
        XCTAssertEqual(collector.revisions().count, revBefore)
    }

    func test_shutdownCancelsIt() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = heldRunner()
        let probe = FakeMetadataProbe()
        probedJob(probe)
        let engine = engine(clock: clock, runner: runner, probe: probe)
        let collector = EventCollector(engine.events)

        let (_, target) = await blockedTarget(engine, collector, probe)
        await engine.deferStartForTest(target, until: Date(timeIntervalSince1970: 1_000_000))

        let deadline = Date().addingTimeInterval(3)
        await engine.shutdown()
        XCTAssertLessThan(Date(), deadline)
    }

    func test_forceStartDropsTheWait_soPauseAndResumeStartAtOnce() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = heldRunner()
        let probe = FakeMetadataProbe()
        probedJob(probe)
        let engine = engine(clock: clock, runner: runner, probe: probe)
        let collector = EventCollector(engine.events)
        let (blocker, target) = await blockedTarget(engine, collector, probe)
        await engine.deferStartForTest(target, until: Date(timeIntervalSince1970: 3600))

        await engine.forceStart(target)
        await engine.cancel(blocker)
        await engine.pause(target)
        await engine.resume(target)

        await expectState(collector, target) { $0 == .running }
    }

    func testCancelDeferralRemovesEntry() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = heldRunner()
        let probe = FakeMetadataProbe()
        probedJob(probe)
        let engine = engine(clock: clock, runner: runner, probe: probe, cap: 0)
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request())
        _ = await collector.waitForState(id) { $0 == .queued }
        await engine.deferStartForTest(id, until: Date(timeIntervalSince1970: 3600))
        await engine.cancelDeferralForTest(id)
        await engine.setCap(1)
        _ = await collector.waitForState(id) { $0 == .running }
        XCTAssertEqual(job(collector, id)?.state, .running)
    }

    func testDueCooldownJobReturnsToQueued() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = heldRunner()
        let probe = FakeMetadataProbe()
        probedJob(probe)
        let engine = engine(clock: clock, runner: runner, probe: probe, cap: 0)
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request())
        let queued = await collector.waitForState(id) { $0 == .queued }
        XCTAssertTrue(queued)
        await engine.enterCooldownForTest(id, until: Date(timeIntervalSince1970: 30))
        let cooled = await engine.currentSnapshot().jobs.first { $0.id == id }
        guard case .cooldown = cooled?.state else {
            return XCTFail("job never entered cooldown")
        }
        clock.advance(by: .seconds(30))
        await engine.fireDueDeferralsForTest()
        let after = await engine.currentSnapshot().jobs.first { $0.id == id }
        XCTAssertEqual(after?.state, .queued)
    }

    func testAnEndedCooldownWithNothingQueuedSendsANewSnapshot() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 1000))
        let runner = FakeProcessRunner()
        runner.script(
            .stderr("ERROR: HTTP Error 429: Too Many Requests", exitCode: 1),
            forPathEndingIn: "yt-dlp"
        )
        let probe = FakeMetadataProbe()
        probedJob(probe)
        let engine = Fix.engine(
            runner: runner, probe: probe, cap: 2, clock: clock,
            tuning: EngineTuning.resolved(environment: ["MG_BACKOFF_LADDER": "1"]),
            maxAutoRetries: 0
        )
        let collector = EventCollector(engine.events)
        let host = RateHost(urlString: "https://youtube.com")
        let summary = { collector.latestSnapshot()?.hostRateSummary[host]?.state }

        let id = await submitJob(engine, Fix.request(url: "https://youtube.com/watch?v=a"))
        _ = await collector.waitForState(id) { _ in summary() != nil && summary() != .normal }
        XCTAssertNotEqual(summary(), .normal)

        var ended = false
        for _ in 0 ..< 8 where !ended {
            clock.advance(by: .seconds(2))
            ended = await collector.waitForState(id, { _ in summary() == .normal }, timeout: 1)
        }
        XCTAssertTrue(ended, "the last snapshot still shows the cooldown")
    }

    private func job(_ collector: EventCollector, _ id: UUID) -> JobSnapshot? {
        collector.latestSnapshot()?.jobs.first { $0.id == id }
    }
}
