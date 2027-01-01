@testable import GrabberKit
import TestSupport
import XCTest

final class EngineRetryIntentTests: XCTestCase {
    private typealias Fix = EngineFixture

    private func engine(
        _ runner: FakeProcessRunner,
        _ probe: FakeMetadataProbe,
        clock: FakeClock,
        maxAutoRetries: Int = 1,
        ffprobeURL: URL? = EngineFixture.ffprobe
    ) -> DownloadEngine {
        let prefs = Preferences(
            defaults: UserDefaults(suiteName: UUID().uuidString)!,
            downloadsFolder: TestLocations.make().downloads
        )
        prefs.maxAutoRetries = maxAutoRetries
        return DownloadEngine(
            dependencies: EngineDependencies(
                runner: runner,
                probe: probe,
                envProbe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
                clock: clock,
                ytDlp: .fixed(Fix.ytDlp),
                jobLogDir: Fix.scratchLogDir(),
                cookieBrowsers: TestLocations.make().browsers,
                locations: TestLocations.make(),
                debugFlags: EngineDebugFlags(concurrencyCapOverride: 1),
                ffprobeURL: ffprobeURL,
                ffprobeIsExecutable: { _ in true }
            ),
            preferences: prefs
        )
    }

    private func job(_ collector: EventCollector, _ id: UUID) -> JobSnapshot? {
        collector.latestSnapshot()?.jobs.first { $0.id == id }
    }

    // What the downloader would have left in the job's working folder.
    private func leavePart(_ runner: FakeProcessRunner) throws -> URL {
        let folder = try XCTUnwrap(runner.launches.first?.currentDirectoryURL)
        let part = folder.appendingPathComponent("download.f137.mp4.part")
        XCTAssertTrue(FileManager.default.createFile(atPath: part.path, contents: Data("partial".utf8)))
        return part
    }

    // Drives a job to terminal .failed, past the single-retry budget.
    private func failedJob(
        _ engine: DownloadEngine,
        _ collector: EventCollector,
        _ clock: FakeClock,
        request: DownloadRequest
    ) async -> UUID {
        let id = await submitJob(engine, request)
        await advanceToFailure(clock, collector, id)
        return id
    }

    // UI "Restart" restores the full budget and keeps what was already downloaded.
    func test_retryPath_networkDownWithPart_resetsAttemptKeepsPart() async throws {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = FakeProcessRunner()
        runner.script(
            .stderr(
                "ERROR: Unable to download webpage: Failed to resolve 'x' "
                    + "(nodename nor servname provided, or not known)",
                exitCode: 1
            ),
            forPathEndingIn: "yt-dlp"
        )
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        let engine = engine(runner, probe, clock: clock)
        let collector = EventCollector(engine.events)

        let id = await failedJob(engine, collector, clock, request: Fix.request())
        XCTAssertEqual(job(collector, id)?.state, .failed(.networkDown))
        let attemptBefore = job(collector, id)?.attempt ?? -1
        XCTAssertGreaterThan(attemptBefore, 0)
        let part = try leavePart(runner)

        await engine.setCap(0)
        await engine.retry(id)
        let after = await engine.currentSnapshot().jobs.first { $0.id == id }

        XCTAssertEqual(after?.attempt, 0, "restart always resets attempt")
        XCTAssertEqual(after?.state, .queued)
        XCTAssertTrue(FileManager.default.fileExists(atPath: part.path), ".part kept")
    }

    func test_retryPath_rateLimited_resetsAttemptKeepsPart() async throws {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = FakeProcessRunner()
        runner.script(.stderr("ERROR: HTTP Error 429", exitCode: 1), forPathEndingIn: "yt-dlp")
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        let engine = engine(runner, probe, clock: clock)
        let collector = EventCollector(engine.events)

        let id = await failedJob(engine, collector, clock, request: Fix.request())
        XCTAssertEqual(job(collector, id)?.state, .failed(.rateLimited()))
        let part = try leavePart(runner)

        await engine.setCap(0)
        await engine.retry(id)
        let after = await engine.currentSnapshot().jobs.first { $0.id == id }

        XCTAssertEqual(after?.attempt, 0, "retry restores the full budget")
        XCTAssertEqual(after?.state, .queued)
        XCTAssertTrue(FileManager.default.fileExists(atPath: part.path), ".part kept")
    }

    func test_retryPath_unplayableClearsIntegrityFields() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = FakeProcessRunner()
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        runner.script(
            .stdout("{\"format\":{\"duration\":\"5\"},\"streams\":[]}", exitCode: 0),
            forPathEndingIn: "ffprobe"
        )
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip", durationSeconds: 600))
        let engine = engine(runner, probe, clock: clock)
        let collector = EventCollector(engine.events)

        let id = await failedJob(engine, collector, clock, request: Fix.request())
        XCTAssertEqual(job(collector, id)?.state, .failed(.unfinishedFile))
        XCTAssertNotNil(job(collector, id)?.integrityVerdict)

        await engine.setCap(0)
        await engine.retry(id)
        let after = await engine.currentSnapshot().jobs.first { $0.id == id }

        XCTAssertEqual(after?.attempt, 0)
        XCTAssertEqual(after?.state, .queued)
        XCTAssertNil(after?.integrityVerdict, "integrity fields cleared on retry")
        XCTAssertNil(after?.actualQuality)
    }

    func test_retryPath_cancelledJob_restartsFresh() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = FakeProcessRunner()
        runner.perRunDelay = .seconds(30)
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        let engine = engine(runner, probe, clock: clock)
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())
        _ = await collector.waitForState(id) { $0 == .queued }
        await engine.cancel(id)
        _ = await collector.waitForState(id) { $0 == .cancelled }

        await engine.setCap(0)
        await engine.retry(id)
        _ = await collector.waitForState(id) { $0 == .queued || $0 == .probing }
        let after = await engine.currentSnapshot().jobs.first { $0.id == id }

        XCTAssertEqual(after?.attempt, 0)
        XCTAssertNotEqual(after?.state, .cancelled)
    }

    func test_restartsAFailureNoAutomaticRetryWouldTouch() async throws {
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

        let launches = runner.launches.count
        await engine.retry(id)
        try await waitUntil(timeout: .seconds(2)) { runner.launches.count > launches }
    }

    func test_noOpOnNonFailedJob() async {
        let clock = FakeClock(now: Date(timeIntervalSince1970: 0))
        let runner = FakeProcessRunner()
        runner.perRunDelay = .seconds(30)
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        let engine = engine(runner, probe, clock: clock)
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())
        _ = await collector.waitForState(id) { $0 == .running }

        await engine.retry(id)
        try? await Task.sleep(for: .milliseconds(30))
        XCTAssertEqual(job(collector, id)?.state, .running)
    }
}
