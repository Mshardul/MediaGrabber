@testable import GrabberKit
import TestSupport
import XCTest

final class EngineDownloadLogTests: XCTestCase {
    private typealias Fix = EngineFixture

    private var directory: URL!

    override func setUpWithError() throws {
        directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-engine-logs-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private func events(named name: String) -> [[String: Any]] {
        guard let text = try? String(contentsOf: directory.appendingPathComponent("app.log"), encoding: .utf8) else {
            return []
        }
        return text.split(separator: "\n").compactMap { line in
            let object = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any]
            return object?["event"] as? String == name ? object : nil
        }
    }

    private func waitForEvents(_ name: String, count: Int) async -> [[String: Any]] {
        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline {
            let found = events(named: name)
            if found.count >= count {
                return found
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return events(named: name)
    }

    private func successProbe() -> FakeMetadataProbe {
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        return probe
    }

    private func fields(_ event: [String: Any]) -> [String: String] {
        event["fields"] as? [String: String] ?? [:]
    }

    func testVerifyAndPublishAreLogged() async {
        let runner = FakeProcessRunner()
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        let engine = Fix.engine(runner: runner, probe: successProbe(), log: LogWriter(directory: directory))
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())
        await expectState(collector, id) { $0 == .completed }

        let verified = await waitForEvents("job.file_verified", count: 1)
        let published = await waitForEvents("job.file_published", count: 1)
        XCTAssertEqual(verified.count, 1)
        XCTAssertEqual(published.count, 1)
    }

    func testJobStateChangesAreLogged() async {
        let runner = FakeProcessRunner()
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        let engine = Fix.engine(runner: runner, probe: successProbe(), log: LogWriter(directory: directory))
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())
        await expectState(collector, id) { $0 == .completed }
        let changes = await waitForEvents("job.state_changed", count: 4).map(fields)

        XCTAssertEqual(changes.compactMap { $0["to"] }, ["probing", "queued", "running", "completed"])
    }

    func testEveryAttemptRecordsItsArgumentsAndHowItEnded() async throws {
        let runner = FakeProcessRunner()
        runner.scripts(
            [
                .stderr("ERROR: [youtube] x: Sign in to confirm you're not a bot", exitCode: 1),
                Fix.completingScript()
            ],
            forPathEndingIn: "yt-dlp"
        )
        let engine = Fix.engine(
            runner: runner,
            probe: FakeMetadataProbe(),
            cap: 1,
            tuning: EngineTuning.resolved(environment: ["MG_BACKOFF_LADDER": "1"]),
            log: LogWriter(directory: directory)
        )
        let collector = EventCollector(engine.events)
        let request = Fix.request(url: "https://www.youtube.com/watch?v=x")
        let meta = try XCTUnwrap(
            { () -> MediaMetadata? in
                if case let .success(meta) = FakeMetadataProbe.success(title: "Clip") {
                    return meta
                }
                return nil
            }()
        )
        guard case let .queued(id) = await engine.submit(request, force: false, prefetchedMetadata: meta) else {
            return XCTFail("expected queued")
        }
        await expectState(collector, id) { $0 == .completed }

        let launched = await waitForEvents("process.launched", count: 2)
        let argv = launched.map { fields($0)["argv"] ?? "" }
        XCTAssertTrue(argv[0].contains("youtube:player_client=default"), "\(argv)")
        XCTAssertTrue(argv[1].contains("youtube:player_client=tv_simply"), "\(argv)")
        XCTAssertEqual(launched.first?["jobID"] as? String, id.uuidString)

        let exited = await waitForEvents("process.exited", count: 2)
        XCTAssertEqual(exited.map { fields($0)["code"] }, ["1", "0"])
        XCTAssertNotNil(fields(exited[0])["duration_ms"])

        let failedEvents = await waitForEvents("job.attempt_failed", count: 1)
        let failed = try XCTUnwrap(failedEvents.first)
        XCTAssertEqual(fields(failed)["error"], "bot_check")
        XCTAssertEqual(fields(failed)["client"], "default")
        XCTAssertEqual(fields(failed)["retrying"], "true")
        await engine.shutdown()
    }

    func testAnUnclassifiedFailureKeepsItsRawErrorLine() async {
        let runner = FakeProcessRunner()
        runner.script(.stderr("ERROR: something nobody has seen before", exitCode: 1), forPathEndingIn: "yt-dlp")
        let engine = Fix.engine(
            runner: runner,
            probe: successProbe(),
            cap: 1,
            tuning: EngineTuning.resolved(environment: ["MG_BACKOFF_LADDER": "1"]),
            maxAutoRetries: 1,
            log: LogWriter(directory: directory)
        )
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request(url: "https://vimeo.com/1"))
        await expectState(collector, id) { state in
            if case .failed = state {
                return true
            }
            return false
        }
        let failedEvents = await waitForEvents("job.attempt_failed", count: 2)
        XCTAssertEqual(failedEvents.map { fields($0)["retrying"] }, ["true", "false"])
        for failed in failedEvents {
            XCTAssertEqual(fields(failed)["error"], "unknown")
            XCTAssertEqual(fields(failed)["detail"], "ERROR: something nobody has seen before")
        }
        await engine.shutdown()
    }

    func testThePasscodeNeverReachesTheLog() async throws {
        let runner = FakeProcessRunner()
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        let engine = Fix.engine(
            runner: runner, probe: successProbe(), cap: 1, log: LogWriter(directory: directory)
        )
        await engine.setPasscode("hunter two", for: "https://zoom.us/rec/share/x")
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request(url: "https://zoom.us/rec/share/x"))
        await expectState(collector, id) { $0 == .completed }
        let launchedEvents = await waitForEvents("process.launched", count: 1)
        let launched = try XCTUnwrap(launchedEvents.first)
        let argv = try XCTUnwrap(fields(launched)["argv"])
        XCTAssertFalse(argv.contains("hunter"))
        await engine.shutdown()
    }
}
