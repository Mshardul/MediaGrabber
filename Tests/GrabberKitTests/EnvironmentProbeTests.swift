@testable import GrabberKit
import TestSupport
import XCTest

final class EnvironmentProbeTests: XCTestCase {
    private let resources = URL(fileURLWithPath: "/bundle/Resources")
    private let support = URL(fileURLWithPath: "/support")

    private func probe(runner: FakeProcessRunner, present: Set<String>) -> EnvironmentProbe {
        EnvironmentProbe(
            tools: ManagedTools(resourceRoot: resources, supportRoot: support, isExecutable: { _ in true }),
            runner: runner,
            isExecutable: { present.contains($0.path) }
        )
    }

    func test_bundledTools_parseVersions() async {
        let runner = FakeProcessRunner()
        runner.script(.stdout("2025.09.26\n"), forPathEndingIn: "yt-dlp")
        runner.script(.stdout("ffmpeg version 8.0 Copyright\n"), forPathEndingIn: "ffmpeg")
        runner.script(.stdout("ffprobe version 8.0 Copyright\n"), forPathEndingIn: "ffprobe")
        let tools = ManagedTools(resourceRoot: resources, supportRoot: support, isExecutable: { _ in true })
        let present = [tools.bundledYtDlp.path, tools.ffmpegURL.path, tools.ffprobeURL.path]
        let report = await probe(runner: runner, present: Set(present)).probe()
        XCTAssertEqual(report.ytDlp?.version, "2025.09.26")
        XCTAssertEqual(report.ffmpeg?.version, "8.0")
        XCTAssertEqual(report.ffprobe?.version, "8.0")
        XCTAssertTrue(report.isReadyForDownloads)
    }

    func test_missingDownloader_isNotReady() async {
        let report = await probe(runner: FakeProcessRunner(), present: []).probe()
        XCTAssertNil(report.ytDlp)
        XCTAssertNil(report.ffmpeg)
        XCTAssertFalse(report.isReadyForDownloads)
    }
}
