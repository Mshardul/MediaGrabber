@testable import GrabberKit
import TestSupport
import XCTest

final class PublishRecoveryTests: XCTestCase {
    private typealias Fix = EngineFixture

    private let locations = TestLocations.make()
    private let destination = EngineFixture.scratchDestFolder()
    private let runner = FakeProcessRunner()
    private let id = UUID()

    private var folder: URL {
        locations.applicationSupport.appendingPathComponent("Working/\(id.uuidString)", isDirectory: true)
    }

    private var target: URL {
        destination.appendingPathComponent("Clip.mp4")
    }

    // What a quit between writing the record and saving the receipt leaves behind.
    private func crashedMidPublish(mode: PublishMode = .exclusive, sourcePresent: Bool) throws {
        try WorkFolderRegistry(locations: locations).add(id, folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if sourcePresent {
            try Data("video".utf8).write(to: folder.appendingPathComponent("download.mp4"))
        }
        let record = PublishRecord(
            source: "download.mp4", finalName: "Clip.mp4", mode: mode, sizeBytes: 5,
            streams: SelectedStreams(video: .unknown, audio: .unknown), quality: "1080p", lengthChecked: true
        )
        try JSONEncoder().encode(record).write(to: folder.appendingPathComponent(PublishRecord.fileName))
    }

    private func restored() async -> JobSnapshot? {
        let engine = Fix.engine(
            runner: runner, probe: FakeMetadataProbe(), persistence: FakeQueuePersisting(), locations: locations
        )
        let row = PersistedJob(
            id: id, request: Fix.request(destFolder: destination), title: "Clip", state: .queued, addedAt: .now
        )
        await engine.restore(active: [row], history: [])
        return await engine.currentSnapshot().jobs.first
    }

    private func contents(_ file: URL) throws -> String {
        try String(contentsOf: file, encoding: .utf8)
    }

    func test_anEmptyClaimLeftByACrashIsReused() async throws {
        try crashedMidPublish(sourcePresent: true)
        let recordFile = folder.appendingPathComponent(PublishRecord.fileName)
        var record = try JSONDecoder().decode(PublishRecord.self, from: Data(contentsOf: recordFile))
        record.claimedName = true
        try record.write(in: folder)
        try Data().write(to: target)

        let job = await restored()

        XCTAssertEqual(job?.outputFiles.map(\.lastPathComponent), ["Clip.mp4"])
        XCTAssertEqual(try contents(target), "video")
    }

    func test_anAbsentDriveLeavesTheJobAsItWas() throws {
        let away = URL(fileURLWithPath: "/Volumes/\(UUID().uuidString)/Downloads")
        try WorkFolderRegistry(locations: locations).add(id, away.appendingPathComponent(".MediaGrabber/\(id)"))

        let outcome = try PublishRecovery(locations: locations).recover(jobID: id, destination: away)

        XCTAssertEqual(outcome, .unreachable)
    }

    func test_crashAfterMoveRestoresAsSaved() async throws {
        try crashedMidPublish(sourcePresent: false)
        try Data("video".utf8).write(to: target)

        let job = await restored()

        XCTAssertEqual(job?.state, .completed)
        XCTAssertEqual(job?.outputFiles.map(\.lastPathComponent), ["Clip.mp4"])
        XCTAssertEqual(job?.actualQuality, "1080p")
        XCTAssertTrue(runner.launches.isEmpty)
    }

    func test_crashBeforeMovePublishesAtLaunch() async throws {
        try crashedMidPublish(sourcePresent: true)

        let job = await restored()

        XCTAssertEqual(job?.state, .completed)
        XCTAssertEqual(try contents(target), "video")
        XCTAssertTrue(runner.launches.isEmpty)
    }

    func test_aNameTakenSinceTheCrashIsNotOverwritten() async throws {
        try crashedMidPublish(sourcePresent: true)
        try Data("mine".utf8).write(to: target)

        let job = await restored()

        XCTAssertEqual(job?.outputFiles.map(\.lastPathComponent), ["Clip (2).mp4"])
        XCTAssertEqual(try contents(target), "mine")
    }

    func test_crashBeforeReplaceMoveDoesNotAcceptTheOldFile() throws {
        try crashedMidPublish(mode: .replace, sourcePresent: true)
        try Data("older".utf8).write(to: target)
        var recovery = PublishRecovery(locations: locations)
        recovery.publisher.trash = { try FileManager.default.removeItem(at: $0) }

        guard case let .published(receipt) = try recovery.recover(jobID: id, destination: destination) else {
            return XCTFail("expected a published file")
        }

        XCTAssertEqual(receipt.file.lastPathComponent, "Clip.mp4")
        XCTAssertEqual(try contents(target), "video")
    }

    func test_aFileOfAnotherSizeDoesNotCompleteTheJob() throws {
        try crashedMidPublish(sourcePresent: false)
        try Data("someone else's".utf8).write(to: target)

        XCTAssertNil(try PublishRecovery(locations: locations).recover(jobID: id, destination: destination))
    }

    func test_aMissingDownloadFolderFailsTheJobAndKeepsTheFile() async throws {
        try crashedMidPublish(sourcePresent: true)
        try FileManager.default.removeItem(at: destination)

        let job = await restored()

        XCTAssertEqual(job?.state, .failed(.destinationUnavailable))
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appendingPathComponent("download.mp4").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: destination.path))
    }

    func test_aNewRunDropsTheOldRecord() async throws {
        runner.script(.stderr("ERROR: Private video", exitCode: 1), forPathEndingIn: "yt-dlp")
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        let engine = Fix.engine(runner: runner, probe: probe, locations: locations)
        let collector = EventCollector(engine.events)
        let jobID = await submitJob(engine, Fix.request(destFolder: destination))
        await expectState(collector, jobID) { state in
            if case .failed = state {
                true
            } else {
                false
            }
        }
        let record = try XCTUnwrap(runner.launches.first?.currentDirectoryURL)
            .appendingPathComponent(PublishRecord.fileName)
        try Data("{}".utf8).write(to: record)
        runner.script(.init(staysRunning: true), forPathEndingIn: "yt-dlp")

        await engine.retry(jobID)
        await waitForLaunches(runner, 2)

        XCTAssertFalse(FileManager.default.fileExists(atPath: record.path))
        await engine.cancel(jobID)
    }
}
