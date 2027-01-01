@testable import GrabberKit
import TestSupport
import XCTest

final class WorkFolderSweepTests: XCTestCase {
    private typealias Fix = EngineFixture

    private let locations = TestLocations.make()
    private let now = Date(timeIntervalSince1970: 10_000_000)

    private var registry: WorkFolderRegistry {
        WorkFolderRegistry(locations: locations)
    }

    private func folder(for id: UUID) throws -> URL {
        let folder = locations.applicationSupport.appendingPathComponent("Working/\(id.uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try registry.add(id, folder)
        return folder
    }

    private func job(_ state: JobState, daysAgo: Int = 0) -> DownloadJob {
        let job = DownloadJob(request: Fix.request())
        job.state = state
        job.finishedAt = now.addingTimeInterval(-TimeInterval(daysAgo) * 86400)
        return job
    }

    private func exists(_ folder: URL) -> Bool {
        FileManager.default.fileExists(atPath: folder.path)
    }

    private func sweep(_ jobs: [DownloadJob], days: Int = 30) throws {
        _ = try WorkFolderSweep.run(jobs: jobs, registry: registry, retentionDays: days, now: now)
    }

    func test_failedFolderExpiresAfterRetention() throws {
        let old = job(.failed(.diskFull), daysAgo: 30)
        let recent = job(.failed(.diskFull), daysAgo: 29)
        let oldFolder = try folder(for: old.id)
        let recentFolder = try folder(for: recent.id)

        try sweep([old, recent])

        XCTAssertFalse(exists(oldFolder))
        XCTAssertTrue(exists(recentFolder))
    }

    func test_neverKeepsForever() throws {
        let old = job(.failed(.diskFull), daysAgo: 900)
        let kept = try folder(for: old.id)

        try sweep([old], days: 0)

        XCTAssertTrue(exists(kept))
    }

    func test_pausedQueuedAndWaitingFoldersAreKept() throws {
        let jobs = [JobState.paused, .queued, .awaitingNameChoice].map { job($0, daysAgo: 900) }
        let folders = try jobs.map { try folder(for: $0.id) }

        try sweep(jobs)

        XCTAssertTrue(folders.allSatisfy(exists))
    }

    func test_registeredFolderWithNoJobIsRemoved() throws {
        let orphan = try folder(for: UUID())

        try sweep([])

        XCTAssertFalse(exists(orphan))
        XCTAssertTrue(try registry.entries().isEmpty)
    }

    func test_aWholeDownloadWithNoJobWaitsOutTheRetentionPeriod() throws {
        let recent = try folder(for: UUID())
        let old = try folder(for: UUID())
        for (folder, daysAgo) in [(recent, 29), (old, 31)] {
            try Data("{}".utf8).write(to: folder.appendingPathComponent(PublishRecord.fileName))
            try FileManager.default.setAttributes(
                [.modificationDate: now.addingTimeInterval(-TimeInterval(daysAgo) * 86400)],
                ofItemAtPath: folder.path
            )
        }

        try sweep([])

        XCTAssertTrue(exists(recent))
        XCTAssertFalse(exists(old))
    }

    func test_damagedListIsRebuiltFromTheFoldersAndItsCopyKept() throws {
        let id = UUID()
        _ = try folder(for: id)
        let list = locations.applicationSupport.appendingPathComponent("workfolders.json")
        try Data("not json".utf8).write(to: list)

        XCTAssertTrue(try registry.repairIfDamaged())

        XCTAssertNotNil(try registry.entries()[id])
        XCTAssertTrue(FileManager.default.fileExists(atPath: list.appendingPathExtension("corrupt").path))
        XCTAssertFalse(try registry.repairIfDamaged())
    }

    func test_unregisteredFolderIsNeverTouched() throws {
        let other = locations.applicationSupport.appendingPathComponent("Working/another-mac")
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)

        try sweep([])

        XCTAssertTrue(exists(other))
    }

    func test_unmountedVolumeIsLeft() throws {
        let id = UUID()
        try registry.add(id, URL(fileURLWithPath: "/Volumes/\(UUID().uuidString)/.MediaGrabber/\(id.uuidString)"))

        try sweep([])

        XCTAssertNotNil(try registry.entries()[id])
    }

    func test_uninstallRemovesRecordedFolders() throws {
        let recorded = try folder(for: UUID())

        try WorkFolderSweep.removeAll(locations: locations)

        XCTAssertFalse(exists(recorded))
    }

    func test_failedLoadDeletesNothing() async throws {
        let persistence = FakeQueuePersisting()
        persistence.stubDamagedLoad()
        let orphan = try folder(for: UUID())
        let engine = Fix.engine(
            runner: FakeProcessRunner(), probe: FakeMetadataProbe(), persistence: persistence, locations: locations
        )

        await engine.restore(active: [], history: [])

        XCTAssertTrue(exists(orphan))
        await engine.shutdown()
    }
}
