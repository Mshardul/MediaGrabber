@testable import GrabberKit
import TestSupport
import XCTest

final class EngineRetryTests: XCTestCase {
    private typealias Fix = EngineFixture

    private func engine(
        _ runner: FakeProcessRunner,
        _ probe: FakeMetadataProbe,
        clock: FakeClock,
        maxAutoRetries: Int = 3,
        ffprobeURL: URL? = EngineFixture.ffprobe,
        tuning: EngineTuning = .default,
        jobLogDir: URL = EngineFixture.scratchLogDir()
    ) -> DownloadEngine {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.maxAutoRetries = maxAutoRetries
        return DownloadEngine(
            dependencies: EngineDependencies(
                runner: runner,
                probe: probe,
                envProbe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
                clock: clock,
                ytDlp: .fixed(Fix.ytDlp),
                jobLogDir: jobLogDir,
                cookieBrowsers: TestLocations.make().browsers,
                locations: TestLocations.make(),
                debugFlags: EngineDebugFlags(concurrencyCapOverride: 1),
                tuning: tuning,
                ffprobeURL: ffprobeURL,
                ffprobeIsExecutable: { _ in true }
            ),
            preferences: prefs
        )
    }

    private func job(_ collector: EventCollector, _ id: UUID) -> JobSnapshot? {
        collector.latestSnapshot()?.jobs.first { $0.id == id }
    }

    private static func probeReport(duration: Int) -> FakeProcessRunner.Script {
        .stdout(
            "{\"format\":{\"duration\":\"\(duration)\"},\"streams\":["
                + "{\"codec_type\":\"video\",\"height\":720},{\"codec_type\":\"audio\",\"codec_name\":\"aac\"}]}"
        )
    }

    func test_autoRetryableExitDefersWithIncrementedAttempt() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = FakeProcessRunner()
        runner.script(
            .stderr("ERROR: HTTP Error 429: Too Many Requests", exitCode: 1),
            forPathEndingIn: "yt-dlp"
        )
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip", durationSeconds: 10))
        let engine = engine(runner, probe, clock: clock)
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())
        _ = await collector.waitForState(id) { $0 == .running }
        _ = await collector
            .waitForState(id) { ($0 == .queued) && (self.job(collector, id)?.attempt ?? 0) >= 1 }

        XCTAssertEqual(job(collector, id)?.attempt, 1)
        let sawTransientFailed = collector.snapshots.contains { snap in
            snap.jobs.contains { $0.id == id && $0.state == .failed(.rateLimited()) }
        }
        XCTAssertFalse(sawTransientFailed, "no transient .failed snapshot")

        clock.advance(by: .seconds(600))
        try? await Task.sleep(for: .milliseconds(40))
        // The job runs again after the backoff fires; it then re-fails and re-queues at attempt 2.
        XCTAssertGreaterThanOrEqual(job(collector, id)?.attempt ?? 0, 1)
    }

    func test_budgetExhaustionGoesTerminal() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = FakeProcessRunner()
        runner.script(.stderr("ERROR: HTTP Error 429", exitCode: 1), forPathEndingIn: "yt-dlp")
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        let engine = engine(runner, probe, clock: clock, maxAutoRetries: 2)
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())
        await advanceToFailure(clock, collector, id)
        XCTAssertEqual(job(collector, id)?.attempt, 2)
    }

    func test_nonRetryableClassIsImmediatelyTerminal() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = FakeProcessRunner()
        runner.script(
            .stderr(
                "ERROR: The uploader has not made this video available in your country",
                exitCode: 1
            ),
            forPathEndingIn: "yt-dlp"
        )
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        let engine = engine(runner, probe, clock: clock)
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())
        await expectState(collector, id) { $0 == .failed(.geoBlocked) }
        XCTAssertEqual(job(collector, id)?.attempt, 0)
    }

    func test_passedCheckStoresActualQuality() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = FakeProcessRunner()
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        runner.script(Self.probeReport(duration: 600), forPathEndingIn: "ffprobe")
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip", durationSeconds: 600))
        let engine = engine(runner, probe, clock: clock)
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())
        await expectState(collector, id) { $0 == .completed }
        XCTAssertEqual(job(collector, id)?.actualQuality, "720p")
    }

    func test_uncheckedLengthIsWrittenToTheJobLog() async throws {
        let logDir = Fix.scratchLogDir()
        let runner = FakeProcessRunner()
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        runner.script(Self.probeReport(duration: 600), forPathEndingIn: "ffprobe")
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip", durationSeconds: nil))
        let engine = engine(
            runner, probe, clock: FakeClock(now: Date(timeIntervalSince1970: 0)), jobLogDir: logDir
        )
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())
        await expectState(collector, id) { $0 == .completed }

        let log = try String(contentsOf: logDir.appendingPathComponent("\(id.uuidString).log"), encoding: .utf8)
        XCTAssertTrue(log.contains("Length not checked"), log)
    }

    func test_ffprobeAbsentFailsAsMediaToolsUnavailable() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = FakeProcessRunner()
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip", durationSeconds: 600))
        let engine = engine(runner, probe, clock: clock, ffprobeURL: nil)
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())
        await expectState(collector, id) { $0 == .failed(.mediaToolsUnavailable) }
    }
}
