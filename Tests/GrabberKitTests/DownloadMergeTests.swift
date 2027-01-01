@testable import GrabberKit
import TestSupport
import XCTest

// The real engine arguments and bundled tools against a local clip with separate video and audio.
final class DownloadMergeTests: XCTestCase {
    private static let tools = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Resources/Tools", isDirectory: true)

    private let destination = EngineFixture.scratchDestFolder()

    func test_videoMergesIntoOnePlayableFile() async throws {
        try await verifyDownload(.video(maxHeight: 1080), container: "mp4", streams: ["audio", "video"])
    }

    func test_m4aIsOnePlayableAudioFile() async throws {
        try await verifyDownload(.audio(format: .m4a), container: nil, streams: ["audio"])
    }

    func test_mp3IsOnePlayableAudioFile() async throws {
        try await verifyDownload(.audio(format: .mp3), container: nil, streams: ["audio"])
    }

    private func verifyDownload(_ kind: DownloadKind, container: String?, streams: [String]) async throws {
        let source = EngineFixture.scratchDestFolder()
        try await makeClip(in: source)
        let server = try await LoopbackFileServer(folder: source)
        defer { server.stop() }
        let engine = engine()
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, DownloadRequest(
            url: server.baseURL.appendingPathComponent("clip.mpd").absoluteString,
            destFolder: destination,
            kind: kind,
            container: container
        ))
        _ = await collector.waitForState(id, { state in
            switch state {
            case .completed, .failed: true
            default: false
            }
        }, timeout: 120)

        let job = try XCTUnwrap(collector.latestSnapshot()?.jobs.first { $0.id == id })
        XCTAssertEqual(job.state, .completed)
        let file = try XCTUnwrap(job.outputFiles.first)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: destination.path), [file.lastPathComponent])
        let found = try await run(
            "ffprobe",
            ["-v", "error", "-show_entries", "stream=codec_type", "-of", "csv=p=0", file.path]
        )
        XCTAssertEqual(found.sorted(), streams)
    }

    // Without Homebrew, so only the bundled tools can be found.
    private struct NoHomebrewRunner: ProcessRunning {
        func run(_ launch: ProcessLaunch) -> ProcessExecution {
            var launch = launch
            var environment = launch.environment ?? ProcessInfo.processInfo.environment
            environment["PATH"] = "/usr/bin:/bin:/usr/sbin:/sbin"
            launch.environment = environment
            return ProcessRunner().run(launch)
        }
    }

    private func engine() -> DownloadEngine {
        let ytDlp = YtDlpLocator.fixed(Self.tools.appendingPathComponent("yt-dlp"))
        let ffmpeg = Self.tools.appendingPathComponent("ffmpeg")
        let locations = TestLocations.make()
        return DownloadEngine(
            dependencies: EngineDependencies(
                runner: NoHomebrewRunner(),
                probe: MetadataProbe(ytDlp: ytDlp, ffmpegURL: ffmpeg, runner: NoHomebrewRunner()),
                envProbe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
                ytDlp: ytDlp,
                jobLogDir: EngineFixture.scratchLogDir(),
                cookieBrowsers: locations.browsers,
                locations: locations,
                ffmpegURL: ffmpeg,
                ffprobeURL: Self.tools.appendingPathComponent("ffprobe")
            ),
            preferences: Preferences(
                defaults: UserDefaults(suiteName: UUID().uuidString)!,
                downloadsFolder: locations.downloads
            )
        )
    }

    private func makeClip(in folder: URL) async throws {
        _ = try await run("ffmpeg", [
            "-v", "error",
            "-f", "lavfi", "-i", "testsrc=size=320x240:rate=25",
            "-f", "lavfi", "-i", "sine=frequency=440",
            "-t", "2",
            "-c:v", "h264_videotoolbox", "-allow_sw", "1", "-pix_fmt", "yuv420p",
            "-c:a", "aac",
            "-f", "dash", "-adaptation_sets", "id=0,streams=v id=1,streams=a",
            folder.appendingPathComponent("clip.mpd").path
        ])
    }

    private func run(_ tool: String, _ arguments: [String]) async throws -> [String] {
        let execution = ProcessRunner().run(ProcessLaunch(
            executableURL: Self.tools.appendingPathComponent(tool), arguments: arguments
        ))
        var output: [String] = []
        var errors: [String] = []
        for await line in execution.lines {
            switch line {
            case let .stdout(text): output.append(text)
            case let .stderr(text): errors.append(text)
            }
        }
        let result = await execution.result()
        XCTAssertEqual(result.exitCode, 0, errors.joined(separator: "\n"))
        return output.filter { !$0.isEmpty }
    }
}
