@testable import GrabberKit
import TestSupport
import XCTest

final class YtDlpLaunchTests: XCTestCase {
    private let ffmpeg = URL(fileURLWithPath: "/Apps/Tools/ffmpeg")
    private let url = "https://example.com/watch?v=abc"
    private var expectedFlags: [String] {
        ["--ignore-config", "--no-plugin-dirs", "--ffmpeg-location", ffmpeg.path]
    }

    private func request(height: Int, language: AudioLanguage = .unspecified) -> DownloadRequest {
        DownloadRequest(
            url: url,
            destFolder: URL(fileURLWithPath: "/Users/x/Movies"),
            kind: .video(maxHeight: height),
            audioLanguage: language
        )
    }

    func test_everyLaunchIgnoresUserConfigAndPlugins() async {
        let download = YtDlpArguments.build(
            for: request(height: 720), ffmpegURL: ffmpeg, concurrentFragments: 4
        )
        let logged = YtDlpArguments.redacted(
            for: request(height: 720), ffmpegURL: ffmpeg, concurrentFragments: 4
        )
        let runner = FakeProcessRunner()
        let probe = MetadataProbe(
            ytDlpURL: URL(fileURLWithPath: "/bin/yt-dlp"), ffmpegURL: ffmpeg, runner: runner
        )
        _ = await probe.probe(url, context: .none)
        _ = await probe.probePlaylist(url, context: .none)

        XCTAssertEqual(runner.launches.count, 2)
        for argv in [download, logged] + runner.launches.map(\.arguments) {
            XCTAssertEqual(Array(argv.prefix(4)), expectedFlags)
        }
    }

    func test_bundledPluginDirsComeAfterNoPluginDirs() throws {
        var context = ExtractorContext.none
        context.pluginDirs = [URL(fileURLWithPath: "/Apps/plugins")]
        let argv = YtDlpArguments.build(
            for: request(height: 720), context: context, ffmpegURL: ffmpeg, concurrentFragments: 4
        )

        let cleared = try XCTUnwrap(argv.firstIndex(of: "--no-plugin-dirs"))
        let added = try XCTUnwrap(argv.firstIndex(of: "--plugin-dirs"))
        XCTAssertLessThan(cleared, added)
    }

    func test_videoSelectorPrefersH264() throws {
        try assertSelector(height: 720, "bv*[height<=720]+ba/b[height<=720]")
        try assertSelector(
            height: 720, language: .code("ja"),
            "bv*[height<=720]+ba[language=ja]/bv*[height<=720]+ba/b[height<=720]"
        )
        try assertSelector(height: .max, "bv*+ba/b")
        try assertSelector(height: .max, language: .code("ja"), "bv*+ba[language=ja]/bv*+ba/b")
    }

    private func assertSelector(
        height: Int, language: AudioLanguage = .unspecified, _ selector: String, line: UInt = #line
    ) throws {
        let argv = YtDlpArguments.build(for: request(height: height, language: language), concurrentFragments: 4)
        XCTAssertEqual(try argv[XCTUnwrap(argv.firstIndex(of: "-f")) + 1], selector, line: line)
        XCTAssertEqual(
            try argv[XCTUnwrap(argv.firstIndex(of: "-S")) + 1], "res,vcodec:h264,acodec:m4a", line: line
        )
    }

    func test_downloadsKeepWarnings() {
        let argv = YtDlpArguments.build(for: request(height: 720), concurrentFragments: 4)
        XCTAssertFalse(argv.contains("--no-warnings"))
    }

    func test_engineDownloadUsesTheBundledTools() async {
        let runner = FakeProcessRunner()
        runner.script(.init(staysRunning: true), forPathEndingIn: "yt-dlp")
        let engine = EngineFixture.engine(runner: runner, probe: FakeMetadataProbe(), ffmpegURL: ffmpeg)
        let job = DownloadJob(request: request(height: 720))

        let argv = await engine.downloadArguments(for: job, cookieArgument: nil, context: .none)

        XCTAssertEqual(Array(argv.prefix(4)), expectedFlags)
    }
}
