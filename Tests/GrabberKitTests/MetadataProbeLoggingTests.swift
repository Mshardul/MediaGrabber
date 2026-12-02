@testable import GrabberKit
import TestSupport
import XCTest

final class MetadataProbeLoggingTests: XCTestCase {
    private let ytDlp = URL(fileURLWithPath: "/opt/homebrew/bin/yt-dlp")
    private let youtube = "https://www.youtube.com/watch?v=8pDeoLrDUUM"
    private var directory: URL!

    override func setUpWithError() throws {
        directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-probe-logs-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private func probe(_ runner: FakeProcessRunner) -> MetadataProbe {
        MetadataProbe(ytDlpURL: ytDlp, runner: runner, log: LogWriter(directory: directory))
    }

    private func processEvents() throws -> [[String: String]] {
        let text = try String(contentsOf: directory.appendingPathComponent("app.log"), encoding: .utf8)
        return try text.split(separator: "\n").compactMap { line in
            let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])
            guard object["event"] as? String == "probe.process" else { return nil }
            return object["fields"] as? [String: String]
        }
    }

    func testAFailedProbeRecordsTheExitCodeTheErrorAndTheArguments() async throws {
        let runner = FakeProcessRunner()
        runner.script(
            .stderr(
                "WARNING: Only images are available for download.\n"
                    + "ERROR: [youtube] 8pDeoLrDUUM: Requested format is not available.",
                exitCode: 1
            ),
            forPathEndingIn: "yt-dlp"
        )
        let context = ExtractorContext(
            pluginDirs: [], potBaseURL: nil, playerClient: "tv_simply", cookieArgument: nil, videoPassword: nil
        )
        let result = await probe(runner).probe(youtube, context: context)
        XCTAssertEqual(result, .failure(.clientRefused))

        let event = try XCTUnwrap(processEvents().first)
        XCTAssertEqual(event["exit_code"], "1")
        XCTAssertEqual(event["outcome"], "clientRefused")
        XCTAssertTrue(try XCTUnwrap(event["argv"]).contains("youtube:player_client=tv_simply"))
        let stderr = try XCTUnwrap(event["stderr"])
        XCTAssertTrue(stderr.contains("WARNING: Only images are available for download."))
        XCTAssertTrue(stderr.contains("ERROR: [youtube] 8pDeoLrDUUM: Requested format is not available."))
        XCTAssertNotNil(try Int(XCTUnwrap(event["duration_ms"])))
    }

    func testASuccessfulProbeIsRecordedToo() async throws {
        let runner = FakeProcessRunner()
        runner.script(.stdout(#"{"title":"Clip","_type":"video"}"#), forPathEndingIn: "yt-dlp")
        _ = await probe(runner).probe(youtube)
        let event = try XCTUnwrap(processEvents().first)
        XCTAssertEqual(event["exit_code"], "0")
        XCTAssertEqual(event["outcome"], "ok")
    }

    func testThePasscodeNeverReachesTheLog() async throws {
        let runner = FakeProcessRunner()
        runner.script(.stderr("ERROR: boom", exitCode: 1), forPathEndingIn: "yt-dlp")
        let context = ExtractorContext(
            pluginDirs: [], potBaseURL: nil, playerClient: nil, cookieArgument: nil, videoPassword: "s3cret-pass"
        )
        _ = await probe(runner).probe("https://zoom.us/rec/share/x", context: context)
        let event = try XCTUnwrap(processEvents().first)
        let argv = try XCTUnwrap(event["argv"])
        XCTAssertFalse(argv.contains("s3cret-pass"))
        XCTAssertTrue(argv.contains("--video-password=<redacted>"))
    }

    func testTheStderrExcerptKeepsOnlyWarningAndErrorLinesAndIsCapped() {
        let noisy = (0 ..< 40).map { "WARNING: line \($0)" }.joined(separator: "\n")
        let longError = "ERROR: " + String(repeating: "x", count: 900)
        let text = "[youtube] Extracting URL\n[debug] chatter\n" + noisy + "\n" + longError
        let excerpt = ProbeStderrExcerpt.make(from: text)
        XCTAssertFalse(excerpt.contains("chatter"))
        XCTAssertFalse(excerpt.contains("Extracting URL"))
        XCTAssertLessThanOrEqual(excerpt.split(separator: "\n").count, 12)
        XCTAssertTrue(excerpt.split(separator: "\n").allSatisfy { $0.count <= 300 })
    }

    func testTheErrorLineSurvivesTheLineCap() {
        let noisy = (0 ..< 40).map { "WARNING: line \($0)" }.joined(separator: "\n")
        let excerpt = ProbeStderrExcerpt.make(from: noisy + "\nERROR: the real cause")
        XCTAssertTrue(excerpt.contains("ERROR: the real cause"))
    }
}
