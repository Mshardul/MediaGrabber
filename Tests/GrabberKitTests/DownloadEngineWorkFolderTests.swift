@testable import GrabberKit
import TestSupport
import XCTest

final class DownloadEngineWorkFolderTests: XCTestCase {
    private typealias Fix = EngineFixture

    func test_missingDestinationFailsTheJob() async {
        let runner = FakeProcessRunner()
        let engine = Fix.engine(runner: runner, probe: probe())
        let collector = EventCollector(engine.events)
        let missing = Fix.scratchDestFolder().appendingPathComponent("unplugged")

        let id = await submitJob(engine, Fix.request(destFolder: missing))

        let failed = await collector.waitForState(id) { $0 == .failed(.destinationUnavailable) }
        XCTAssertTrue(failed)
        XCTAssertTrue(runner.launches.isEmpty)
    }

    func test_downloadRunsInItsWorkingFolder() async {
        let runner = FakeProcessRunner()
        runner.script(.init(staysRunning: true), forPathEndingIn: "yt-dlp")
        let engine = Fix.engine(runner: runner, probe: probe())
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())

        let launched = await collector.waitForState(id) { $0 == .running }
        XCTAssertTrue(launched)
        for _ in 0 ..< 500 where runner.launches.isEmpty {
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(runner.launches.first?.currentDirectoryURL?.lastPathComponent, id.uuidString)
        await engine.cancel(id)
    }

    func test_cancelAndRemoveDeleteAfterTheRunEnds() async throws {
        for removes in [false, true] {
            let runner = FakeProcessRunner()
            runner.script(.init(staysRunning: true), forPathEndingIn: "yt-dlp")
            let engine = Fix.engine(runner: runner, probe: probe())
            let id = await submitJob(engine, Fix.request())
            for _ in 0 ..< 500 where runner.launches.isEmpty {
                try? await Task.sleep(for: .milliseconds(10))
            }
            let folder = try XCTUnwrap(runner.launches.first?.currentDirectoryURL)
            XCTAssertTrue(FileManager.default.fileExists(atPath: folder.path))

            if removes {
                await engine.remove(id)
            } else {
                await engine.cancel(id)
            }

            for _ in 0 ..< 500 where FileManager.default.fileExists(atPath: folder.path) {
                try? await Task.sleep(for: .milliseconds(10))
            }
            XCTAssertFalse(FileManager.default.fileExists(atPath: folder.path), removes ? "remove" : "cancel")
        }
    }

    func test_downloadArgvHoldsNoUserPath() {
        let request = DownloadRequest(
            url: "https://example.com/v",
            destFolder: URL(fileURLWithPath: "/Users/x/Movies"),
            kind: .video(maxHeight: 720),
            filenameTemplate: "%(uploader)s - %(title)s.%(ext)s"
        )

        let argv = YtDlpArguments.build(for: request, concurrentFragments: 4)

        XCTAssertFalse(argv.contains("-P"))
        XCTAssertFalse(argv.contains { $0.contains("/Users/x") || $0.contains("uploader)s -") })
        XCTAssertEqual(argv.firstIndex(of: "-o").map { argv[$0 + 1] }, "download.%(ext)s")
        XCTAssertTrue(argv.contains("--no-quiet"))
        XCTAssertTrue(argv.contains("postprocess:MGPOST|"))
        XCTAssertTrue(argv.contains("after_move:MGFILE|%(.{filepath})j"))
        XCTAssertTrue(argv.contains(
            "before_dl:MGSEL|%(.{title,id,uploader,upload_date,extractor,duration,vcodec,acodec})j"
        ))
    }

    func test_missingDownloaderStillHaltsTheQueue() async {
        let runner = FakeProcessRunner()
        let engine = Fix.engine(runner: runner, probe: probe(), ytDlpIsExecutable: { _ in false })
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request())

        let halted = await collector.waitForState(id) { _ in collector.latestSnapshot()?.queueHalt == .depMissing }
        XCTAssertTrue(halted)
        XCTAssertTrue(runner.launches.isEmpty)
    }

    private func probe() -> FakeMetadataProbe {
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        return probe
    }
}
