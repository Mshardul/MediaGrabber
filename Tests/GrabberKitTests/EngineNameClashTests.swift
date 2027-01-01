@testable import GrabberKit
import TestSupport
import XCTest

final class EngineNameClashTests: XCTestCase {
    private typealias Fix = EngineFixture

    private let destination = EngineFixture.scratchDestFolder()
    private let locations = TestLocations.make()
    private let runner = FakeProcessRunner()
    private let persistence = FakeQueuePersisting()

    private var target: URL {
        destination.appendingPathComponent("Clip.mp4")
    }

    private static let selected = ProcessLine.stdout(
        "MGSEL|{\"title\":\"Clip\",\"id\":\"x\",\"vcodec\":\"h264\",\"acodec\":\"aac\"}"
    )

    override func setUpWithError() throws {
        runner.script(.init(), forPathEndingIn: "yt-dlp")
        try Data("mine".utf8).write(to: target)
    }

    private func engine() -> DownloadEngine {
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        return Fix.engine(runner: runner, probe: probe, persistence: persistence, locations: locations)
    }

    private func contents(_ file: URL) throws -> String {
        try String(contentsOf: file, encoding: .utf8)
    }

    private func row(_ engine: DownloadEngine, _ id: UUID) async -> JobSnapshot? {
        await engine.currentSnapshot().jobs.first { $0.id == id }
    }

    private func waiting(_ engine: DownloadEngine, _ collector: EventCollector) async -> UUID {
        let id = await submitJob(engine, Fix.request(destFolder: destination))
        await expectState(collector, id) { $0 == .awaitingNameChoice }
        return id
    }

    private func asked(_ engine: DownloadEngine, _: EventCollector) async -> UUID {
        runner.script(.init(lines: [Self.selected], staysRunning: true), forPathEndingIn: "yt-dlp")
        let id = await submitJob(engine, Fix.request(destFolder: destination))
        for _ in 0 ..< 200 {
            if await row(engine, id)?.nameClash != nil {
                return id
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("never asked")
        return id
    }

    func test_takenNameAsksWhileDownloading() async {
        let engine = engine()
        let collector = EventCollector(engine.events)

        let id = await asked(engine, collector)

        let job = await row(engine, id)
        XCTAssertEqual(job?.state, .running)
        XCTAssertEqual(job?.nameClash, "Clip.mp4")
        await engine.cancel(id)
    }

    func test_skipWhileDownloadingCancelsAndKeepsTheFile() async throws {
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await asked(engine, collector)

        await engine.resolveNameClash(id, .skip)

        await expectState(collector, id) { $0 == .cancelled }
        XCTAssertEqual(try contents(target), "mine")
    }

    func test_unansweredClashWaitsWithoutASlotOrAnOverwrite() async throws {
        let engine = engine()
        let collector = EventCollector(engine.events)

        let id = await waiting(engine, collector)

        let job = await row(engine, id)
        XCTAssertEqual(job?.nameClash, "Clip.mp4")
        XCTAssertEqual(job?.availableActions, [.chooseName, .remove, .openInBrowser, .showLog])
        XCTAssertEqual(try contents(target), "mine")
        XCTAssertEqual(persistence.lastQueueSave?.first?.state, .awaitingNameChoice)
        XCTAssertEqual(persistence.lastHistorySave?.count, 0)
    }

    func test_keepBothWritesANumberedName() async throws {
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await waiting(engine, collector)

        await engine.resolveNameClash(id, .keepBoth)

        let job = await row(engine, id)
        XCTAssertEqual(job?.state, .completed)
        XCTAssertEqual(job?.outputFiles.map(\.lastPathComponent), ["Clip (2).mp4"])
        XCTAssertEqual(try contents(target), "mine")
        XCTAssertNil(job?.nameClash)
    }

    func test_replacePutsTheNewFileAtTheTakenName() async throws {
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await waiting(engine, collector)

        await engine.resolveNameClash(id, .replace)

        let state = await row(engine, id)?.state
        XCTAssertEqual(state, .completed)
        XCTAssertEqual(try contents(target), "video")
    }

    func test_skipOfAWaitingJobDiscardsTheDownload() async throws {
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await waiting(engine, collector)
        let folder = try XCTUnwrap(runner.launches.first?.currentDirectoryURL)

        await engine.resolveNameClash(id, .skip)

        await expectState(collector, id) { $0 == .cancelled }
        for _ in 0 ..< 200 where FileManager.default.fileExists(atPath: folder.path) {
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: folder.path))
        XCTAssertEqual(try contents(target), "mine")
    }

    func test_cancelLeavesAWaitingJob() async {
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await waiting(engine, collector)

        await engine.cancel(id)

        let state = await row(engine, id)?.state
        XCTAssertEqual(state, .awaitingNameChoice)
    }

    func test_waitingJobSurvivesRestoreAndDoesNotRedownload() async throws {
        let first = engine()
        let collector = EventCollector(first.events)
        let id = await waiting(first, collector)
        let saved = try XCTUnwrap(persistence.lastQueueSave)
        let second = engine()
        let launches = runner.launches.count

        await second.restore(active: saved, history: [])

        let job = await row(second, id)
        XCTAssertEqual(job?.state, .awaitingNameChoice)
        XCTAssertEqual(job?.nameClash, "Clip.mp4")
        await second.resolveNameClash(id, .keepBoth)
        let state = await row(second, id)?.state
        XCTAssertEqual(state, .completed)
        XCTAssertEqual(runner.launches.count, launches)
    }

    func test_twoVideosOfOnePlaylistWithOneTitleKeepBoth() async throws {
        try FileManager.default.removeItem(at: target)
        let engine = engine()
        let collector = EventCollector(engine.events)
        let group = UUID()
        let items = ["a", "b"].map { name in
            PlaylistSubmitItem(
                request: Fix.request(url: "https://archive.org/details/\(name)", destFolder: destination),
                force: false, prefetched: nil, playlistGroupID: group, playlistIndex: name == "a" ? 1 : 2
            )
        }

        let ids = await engine.submitPlaylistItems(items)
        for id in ids {
            await expectState(collector, id) { $0 == .completed }
        }

        XCTAssertEqual(
            try FileManager.default.contentsOfDirectory(atPath: destination.path).sorted(),
            ["Clip (2).mp4", "Clip.mp4"]
        )
    }

    func test_replaceKeepsTheOldFileUntilVerified() async throws {
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await asked(engine, collector)

        await engine.resolveNameClash(id, .replace)

        XCTAssertEqual(try contents(target), "mine")
        await engine.cancel(id)
    }

    func test_duplicateCheckIgnoresTheChoice() async {
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await asked(engine, collector)
        await engine.resolveNameClash(id, .keepBoth)

        let again = await engine.submit(Fix.request(destFolder: destination), force: false, prefetchedMetadata: nil)

        XCTAssertEqual(again, .duplicateExists(existing: id, wasCompleted: false))
        await engine.cancel(id)
    }

    func test_aReplaceChosenAtSubmitNeverReplacesASibling() async throws {
        let engine = engine()
        let collector = EventCollector(engine.events)
        let group = UUID()
        let items = ["a", "b"].map { name in
            PlaylistSubmitItem(
                request: Fix.request(url: "https://archive.org/details/\(name)", destFolder: destination),
                force: false, prefetched: nil, playlistGroupID: group, playlistIndex: name == "a" ? 1 : 2,
                nameChoice: .replace
            )
        }

        let ids = await engine.submitPlaylistItems(items)
        for id in ids {
            await expectState(collector, id) { $0 == .completed }
        }

        XCTAssertEqual(
            try FileManager.default.contentsOfDirectory(atPath: destination.path).sorted(),
            ["Clip (2).mp4", "Clip.mp4"]
        )
        XCTAssertEqual(try contents(target), "video")
    }

    private func playlist(_ engine: DownloadEngine, _ names: [String]) async -> [UUID] {
        let group = UUID()
        let items = names.enumerated().map { index, name in
            PlaylistSubmitItem(
                request: Fix.request(url: "https://archive.org/details/\(name)", destFolder: destination),
                force: false, prefetched: nil, playlistGroupID: group, playlistIndex: index + 1
            )
        }
        return await engine.submitPlaylistItems(items)
    }

    func test_replacingTwiceNeverReplacesASibling() async throws {
        let engine = engine()
        let collector = EventCollector(engine.events)
        let ids = await playlist(engine, ["a", "b"])
        for id in ids {
            await expectState(collector, id) { $0 == .awaitingNameChoice }
        }

        for id in ids {
            await engine.resolveNameClash(id, .replace)
        }

        XCTAssertEqual(
            try FileManager.default.contentsOfDirectory(atPath: destination.path).sorted(),
            ["Clip (2).mp4", "Clip.mp4"]
        )
        XCTAssertEqual(try contents(target), "video")
    }

    func test_aRemovedSiblingIsStillNeverReplaced() async throws {
        try FileManager.default.removeItem(at: target)
        let engine = engine()
        let collector = EventCollector(engine.events)
        let group = UUID()
        func add(_ name: String) async -> UUID {
            await engine.submitPlaylistItems([PlaylistSubmitItem(
                request: Fix.request(url: "https://archive.org/details/\(name)", destFolder: destination),
                force: false, prefetched: nil, playlistGroupID: group, playlistIndex: 1, nameChoice: .replace
            )])[0]
        }
        let first = await add("a")
        await expectState(collector, first) { $0 == .completed }
        await engine.remove(first)

        let second = await add("b")
        await expectState(collector, second) { $0 == .completed }

        XCTAssertEqual(
            try FileManager.default.contentsOfDirectory(atPath: destination.path).sorted(),
            ["Clip (2).mp4", "Clip.mp4"]
        )
    }

    func test_siblingNamesThatDifferOnlyInCaseAreTheSameFile() throws {
        let other = destination.appendingPathComponent("CLIP.mp4")
        try XCTSkipUnless(FileManager.default.fileExists(atPath: other.path), "needs a disk that ignores case")

        XCTAssertEqual(FileStat(target), FileStat(other))
    }

    func test_anAnswerIsNotReusedByRestart() async {
        let engine = engine()
        let collector = EventCollector(engine.events)
        let id = await asked(engine, collector)
        await engine.resolveNameClash(id, .keepBoth)
        await engine.cancel(id)
        await expectState(collector, id) { $0 == .cancelled }
        runner.script(.init(), forPathEndingIn: "yt-dlp")

        await engine.retry(id)

        await expectState(collector, id) { $0 == .awaitingNameChoice }
    }
}
