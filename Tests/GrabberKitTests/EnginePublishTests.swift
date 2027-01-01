@testable import GrabberKit
import TestSupport
import XCTest

final class EnginePublishTests: XCTestCase {
    private typealias Fix = EngineFixture

    private let destination = EngineFixture.scratchDestFolder()
    private let runner = FakeProcessRunner()

    override func setUp() {
        runner.script(.init(), forPathEndingIn: "yt-dlp")
    }

    private func engine(persistence: any QueuePersisting = NoopPersisting(), ffprobe: URL? = Fix.ffprobe)
        -> DownloadEngine
    {
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        return Fix.engine(runner: runner, probe: probe, persistence: persistence, ffprobeURL: ffprobe)
    }

    private func job(_ collector: EventCollector, _ id: UUID) -> JobSnapshot? {
        collector.latestSnapshot()?.jobs.first { $0.id == id }
    }

    private func download(_ engine: DownloadEngine, _ collector: EventCollector) async -> UUID {
        let id = await submitJob(engine, Fix.request(destFolder: destination))
        let ended = await collector.waitForState(id) { state in
            switch state {
            case .completed, .failed: true
            default: false
            }
        }
        XCTAssertTrue(ended, "the download never ended")
        return id
    }

    private var workFolder: URL? {
        runner.launches.first?.currentDirectoryURL
    }

    private func isGone(_ folder: URL) async -> Bool {
        for _ in 0 ..< 200 where FileManager.default.fileExists(atPath: folder.path) {
            try? await Task.sleep(for: .milliseconds(10))
        }
        return !FileManager.default.fileExists(atPath: folder.path)
    }

    private func delivered() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: destination.path).sorted()
    }

    func test_theFileIsPublishedUnderItsNameAndTheWorkingFolderGoes() async throws {
        let persistence = FakeQueuePersisting()
        let engine = engine(persistence: persistence)
        let collector = EventCollector(engine.events)

        let id = await download(engine, collector)

        XCTAssertEqual(job(collector, id)?.state, .completed)
        XCTAssertEqual(try delivered(), ["Clip.mp4"])
        XCTAssertEqual(job(collector, id)?.outputFiles.map(\.lastPathComponent), ["Clip.mp4"])
        XCTAssertEqual(job(collector, id)?.sizeBytes, 5)
        XCTAssertEqual(persistence.lastHistorySave?.first?.receipt?.file.lastPathComponent, "Clip.mp4")
        let folder = try XCTUnwrap(workFolder)
        let gone = await isGone(folder)
        XCTAssertTrue(gone)
    }

    func test_aTakenNameIsNeverOverwritten() async throws {
        try Data("mine".utf8).write(to: destination.appendingPathComponent("Clip.mp4"))
        let engine = engine()
        let collector = EventCollector(engine.events)

        let id = await submitJob(engine, Fix.request(destFolder: destination))
        await expectState(collector, id) { $0 == .awaitingNameChoice }

        XCTAssertEqual(try delivered(), ["Clip.mp4"])
        XCTAssertEqual(try String(contentsOf: destination.appendingPathComponent("Clip.mp4"), encoding: .utf8), "mine")
    }

    func test_exitZeroWithNoReportIsUnfinished() async throws {
        runner.script(.init(producesFile: false), forPathEndingIn: "yt-dlp")
        let engine = engine()
        let collector = EventCollector(engine.events)

        let id = await download(engine, collector)

        XCTAssertEqual(job(collector, id)?.state, .failed(.unfinishedFile))
        XCTAssertEqual(try delivered(), [])
    }

    func test_unplayableFileIsDeletedAndNotRetried() async throws {
        runner.script(
            .stdout("{\"format\":{\"duration\":\"36000\"},\"streams\":[]}"), forPathEndingIn: "ffprobe"
        )
        let engine = engine()
        let collector = EventCollector(engine.events)

        let id = await download(engine, collector)

        XCTAssertEqual(job(collector, id)?.state, .failed(.unfinishedFile))
        XCTAssertEqual(job(collector, id)?.attempt, 0)
        XCTAssertEqual(try delivered(), [])
        let folder = try XCTUnwrap(workFolder)
        XCTAssertFalse(FileManager.default.fileExists(atPath: folder.path), "restart must start empty")
    }

    func test_uncheckedFileIsKeptAndRestartOnlyChecksIt() async throws {
        runner.scripts(
            [.stderr("crashed", exitCode: 139), .stdout("{\"format\":{\"duration\":\"36000\"},\"streams\":[{"
                    + "\"codec_type\":\"video\",\"height\":1080},{\"codec_type\":\"audio\",\"codec_name\":\"aac\"}]}")],
            forPathEndingIn: "ffprobe"
        )
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await download(engine, collector)
        XCTAssertEqual(job(collector, id)?.state, .failed(.fileCheckFailed))
        XCTAssertEqual(try delivered(), [])
        let downloads = runner.launches.filter { $0.executableURL == Fix.ytDlp }.count

        await engine.retry(id)
        await expectState(collector, id) { $0 == .completed }

        XCTAssertEqual(runner.launches.filter { $0.executableURL == Fix.ytDlp }.count, downloads)
        XCTAssertEqual(try delivered(), ["Clip.mp4"])
    }

    func test_folderStaysWhenTheReceiptWriteFails() async throws {
        let persistence = FakeQueuePersisting()
        persistence.stubFlushFailures(["disk full"])
        let engine = engine(persistence: persistence)
        let collector = EventCollector(engine.events)

        _ = await download(engine, collector)
        for _ in 0 ..< 200 where persistence.flushCount == 0 {
            try? await Task.sleep(for: .milliseconds(10))
        }

        XCTAssertGreaterThan(persistence.flushCount, 0)
        let folder = try XCTUnwrap(workFolder)
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.path))
    }

    private func runningDownload(_ engine: DownloadEngine, _ collector: EventCollector) async -> UUID {
        runner.script(.init(staysRunning: true), forPathEndingIn: "yt-dlp")
        let id = await submitJob(engine, Fix.request(destFolder: destination))
        await waitForLaunches(runner, 1)
        await expectState(collector, id) { $0 == .running }
        return id
    }

    func test_cancelDeletesTheWorkingFolderOnceTheRunHasStopped() async throws {
        runner.stopDelay = .milliseconds(100)
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await runningDownload(engine, collector)
        let folder = try XCTUnwrap(workFolder)

        await engine.cancel(id)

        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.path), "the run has not stopped yet")
        let gone = await isGone(folder)
        XCTAssertTrue(gone)
    }

    func test_removeDeletesTheWorkingFolderAndNothingInTheDownloadFolder() async throws {
        let other = destination.appendingPathComponent("Clip.mp4.part")
        try Data("theirs".utf8).write(to: other)
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await runningDownload(engine, collector)
        let folder = try XCTUnwrap(workFolder)

        await engine.remove(id)

        let gone = await isGone(folder)
        XCTAssertTrue(gone)
        XCTAssertEqual(try delivered(), ["Clip.mp4.part"])
    }

    func test_receiptSurvivesRestore() async throws {
        let persistence = FakeQueuePersisting()
        let first = engine(persistence: persistence)
        let collector = EventCollector(first.events)
        _ = await download(first, collector)
        let saved = try XCTUnwrap(persistence.lastHistorySave)
        let second = engine(persistence: FakeQueuePersisting())

        await second.restore(active: [], history: saved)

        let restored = await second.currentSnapshot().jobs.first
        XCTAssertEqual(restored?.state, .completed)
        XCTAssertEqual(restored?.outputFiles.map(\.lastPathComponent), ["Clip.mp4"])
    }
}
