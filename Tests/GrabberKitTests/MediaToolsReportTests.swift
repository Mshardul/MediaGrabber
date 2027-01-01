@testable import GrabberKit
import TestSupport
import XCTest

final class MediaToolsReportTests: XCTestCase {
    private let both = "[debug] exe versions: ffmpeg 7.1.1 (setts), ffprobe 7.1.1"
    private let page = ProcessLine.stdout("{\"title\":\"Clip\"}")

    private func check(_ stderr: [String]) async -> Result<MediaMetadata, MetadataError> {
        let runner = FakeProcessRunner()
        runner.script(.init(lines: stderr.map(ProcessLine.stderr) + [page]), forPathEndingIn: "yt-dlp")
        let probe = MetadataProbe(ytDlpURL: URL(fileURLWithPath: "/tools/yt-dlp"), runner: runner)
        return await probe.check(CanaryProbe.url)
    }

    func test_parsesVersionsAndNone() {
        let found = MediaToolsReport.parse(both)
        let none = MediaToolsReport.parse("[debug] exe versions: none")

        XCTAssertEqual(found?.ffmpeg, true)
        XCTAssertEqual(found?.ffprobe, true)
        XCTAssertEqual(none?.ffmpeg, false)
        XCTAssertEqual(none?.ffprobe, false)
        XCTAssertNil(MediaToolsReport.parse("WARNING: something else"))
    }

    func test_missingFfprobeIsOmittedFromTheLine() {
        let report = MediaToolsReport.parse("[debug] exe versions: ffmpeg 7.1.1 (setts)")

        XCTAssertEqual(report?.ffmpeg, true)
        XCTAssertEqual(report?.ffprobe, false)
    }

    func test_checkFailsWhenFfmpegIsNotFound() async {
        let missing = await check(["[debug] exe versions: none"])
        let found = await check([both])

        XCTAssertEqual(missing, .failure(.mediaToolsUnavailable))
        XCTAssertEqual(try? found.get().title, "Clip")
    }

    func test_verboseOutputIsNotLogged() async throws {
        let runner = FakeProcessRunner()
        let lines = ["[debug] Proxy map: {'all': 'http://user:secret@host'}", both].map(ProcessLine.stderr)
        runner.script(.init(lines: lines + [page]), forPathEndingIn: "yt-dlp")
        let directory = TestLocations.make().jobLogs
        let log = LogWriter(directory: directory)
        let probe = MetadataProbe(ytDlpURL: URL(fileURLWithPath: "/tools/yt-dlp"), runner: runner, log: log)

        _ = await probe.check(CanaryProbe.url)

        let written = try String(contentsOf: directory.appendingPathComponent("app.log"), encoding: .utf8)
        XCTAssertFalse(written.contains("secret"))
        XCTAssertFalse(written.contains("Proxy map"))
    }
}
