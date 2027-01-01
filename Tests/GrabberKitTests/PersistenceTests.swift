@testable import GrabberKit
import TestSupport
import XCTest

final class PersistenceTests: PersistenceTestCase {
    // MARK: - Round-trips

    func test_roundTripQueueFile() throws {
        let file = QueueFile(schemaVersion: 1, jobs: [job(1), job(2)])
        let data = try JSONEncoder().encode(file)
        let decoded = try JSONDecoder().decode(QueueFile.self, from: data)
        XCTAssertEqual(decoded.jobs, file.jobs)
    }

    func test_roundTripHistoryFile() throws {
        let file = HistoryFile(
            schemaVersion: 1,
            jobs: [job(1, state: .completed, finishedAt: .init())]
        )
        let data = try JSONEncoder().encode(file)
        XCTAssertEqual(try JSONDecoder().decode(HistoryFile.self, from: data).jobs, file.jobs)
    }

    func test_roundTripColumnsFile() throws {
        var config = ColumnConfig.default
        config.sortColumn = .progress
        config.sortDirection = .descending
        config.columnFilters = [.type: ["Video"]]
        let file = ColumnsFile(schemaVersion: 1, config: config)
        let data = try JSONEncoder().encode(file)
        let decoded = try JSONDecoder().decode(ColumnsFile.self, from: data)
        XCTAssertEqual(decoded.config, config)
    }

    func test_downloadRequestFullRoundTripEquality() throws {
        let deep = URL(fileURLWithPath: "/Users/x/Movies/Archive/2026/clips")
        let requests = [
            request(
                kind: .video(maxHeight: 720),
                container: "mkv",
                template: "%(id)s.%(ext)s",
                dest: deep
            ),
            request(kind: .audio(format: .mp3), container: nil, template: "a/%(title)s.%(ext)s")
        ]
        for original in requests {
            let persisted = PersistedJob(
                id: UUID(), request: original, state: .queued, addedAt: .init()
            )
            let data = try JSONEncoder().encode(persisted)
            let decoded = try JSONDecoder().decode(PersistedJob.self, from: data)
            XCTAssertEqual(decoded.request, original)
        }
    }

    func test_aRestartedJobStaysInHistoryWhenTheQueueCannotBeWritten() async throws {
        let restarted = job(1, state: .completed, finishedAt: .init())
        let persistence = Persistence(dir: dir, log: LogWriter(directory: dir))
        persistence.savePlaylistGroups([])
        persistence.saveHistory([restarted])
        _ = await persistence.flushNow()
        let queue = dir.appendingPathComponent("queue.json")
        try? FileManager.default.removeItem(at: queue)
        try FileManager.default.createDirectory(at: queue, withIntermediateDirectories: true)

        persistence.saveQueue([job(1)])
        persistence.saveHistory([])
        _ = await persistence.flushNow()

        XCTAssertEqual(persistence.loadHistory().map(\.id), [restarted.id])
    }

    func test_anUnreadableHistoryIsCopiedBeforeItIsReplaced() throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let history = dir.appendingPathComponent("history.json")
        try Data("not json".utf8).write(to: history)

        _ = Persistence(dir: dir, log: LogWriter(directory: dir)).loadHistory()

        XCTAssertTrue(FileManager.default.fileExists(atPath: history.appendingPathExtension("corrupt").path))
    }

    // MARK: - Clamp + restore mapping

    func test_runningAndProbingClampToQueued() {
        XCTAssertEqual(PersistedState.persisted(from: .running), .queued)
        XCTAssertEqual(PersistedState.persisted(from: .probing), .queued)
        XCTAssertEqual(PersistedState.persisted(from: .waitingForNetwork), .queued)
        XCTAssertEqual(PersistedState.persisted(from: .cooldown(until: .init())), .queued)
    }

    func test_restoredFailedJob_becomesUnknownRaw() {
        let state = PersistedState.failed(reason: "boom").restoredJobState
        guard case let .failed(.unknown(raw)) = state else {
            return XCTFail("expected .failed(.unknown)")
        }
        XCTAssertEqual(raw, "boom")
    }

    // MARK: - Order

    func test_queueOrderPreservedOnRestore() async {
        let persistence = makePersistence()
        let outOfOrder = [job(3), job(1), job(2)]
        persistence.saveQueue(outOfOrder)
        await flush(persistence)

        let loaded = makePersistence().loadQueue()
        XCTAssertEqual(loaded.map(\.id), outOfOrder.map(\.id))
    }

    // MARK: - History cap

    func test_historyCapAt200() async {
        let persistence = makePersistence()
        let jobs = (0 ..< 201).map {
            job(
                $0 % 10,
                state: .completed,
                finishedAt: Date(timeIntervalSince1970: TimeInterval($0))
            )
        }
        persistence.saveHistory(jobs)
        await flush(persistence)

        let loaded = makePersistence().loadHistory()
        XCTAssertEqual(loaded.count, 200)
        // The oldest finishedAt (index 0) is the one dropped.
        XCTAssertFalse(loaded.contains { $0.finishedAt == Date(timeIntervalSince1970: 0) })
    }

    // MARK: - Debounce / skip

    func test_changeWithinDebounceThenFlushNow_isWritten() async {
        let persistence = makePersistence()
        persistence.saveQueue([job(1)])
        // Do not advance the clock past the 500 ms debounce.
        await flush(persistence)
        XCTAssertEqual(makePersistence().loadQueue().map(\.id), [job(1).id])
    }

    func test_identicalProjection_noSecondWrite() async throws {
        let persistence = makePersistence()
        persistence.saveQueue([job(1)])
        await flush(persistence)
        let url = dir.appendingPathComponent("queue.json")
        let firstModified = try FileManager.default
            .attributesOfItem(atPath: url.path)[.modificationDate] as? Date

        try await Task.sleep(for: .milliseconds(20))
        persistence.saveQueue([job(1)])
        await flush(persistence)
        let secondModified = try FileManager.default
            .attributesOfItem(atPath: url.path)[.modificationDate] as? Date

        XCTAssertEqual(firstModified, secondModified)
    }

    // MARK: - Columns lenient decode

    func test_columnsUnknownColumnDropped() throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let json = """
        { "schemaVersion": 1, "config": {
          "visibleColumns": ["title", "bogus", "status"],
          "columnOrder": ["title", "status", "actions"],
          "columnFilters": {}
        }}
        """
        try Data(json.utf8).write(to: dir.appendingPathComponent("columns.json"))
        let config = try XCTUnwrap(makePersistence().loadColumns())
        XCTAssertFalse(config.visibleColumns.map(\.rawValue).contains("bogus"))
        XCTAssertTrue(config.visibleColumns.contains(.title))
    }

    func test_columnsMissingKnownColumnAppended() throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let json = """
        { "schemaVersion": 1, "config": {
          "visibleColumns": ["title", "actions"],
          "columnOrder": ["title", "actions"],
          "columnFilters": {}
        }}
        """
        try Data(json.utf8).write(to: dir.appendingPathComponent("columns.json"))
        let config = try XCTUnwrap(makePersistence().loadColumns())
        XCTAssertTrue(config.columnOrder.contains(.status))
        XCTAssertEqual(config.columnOrder.last, .actions)
    }

    // MARK: - Write failure

    func test_writeThrow_thenSuccess_recovers() async throws {
        // Point the persistence dir at a path whose parent is a file → createDirectory fails.
        let blocker = dir.appendingPathComponent("blocker")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: blocker)
        let badPersistence = Persistence(
            dir: blocker.appendingPathComponent("sub"),
            clock: clock,
            log: LogWriter(directory: dir.appendingPathComponent("logs"))
        )
        let notices = Locked<[String]>([])
        badPersistence.reportSaveFailure { sentence in
            notices.mutate { $0.append(sentence) }
        }
        badPersistence.saveQueue([job(1)])
        await badPersistence.flushNow()
        let failed = await badPersistence.didFirstWriteFail
        XCTAssertTrue(failed)
        XCTAssertEqual(
            notices.read { $0 },
            [
                "The download list couldn't be saved to MediaGrabber's app data. "
                    + "Check your disk, then restart MediaGrabber."
            ]
        )

        try FileManager.default.removeItem(at: blocker)
        badPersistence.saveQueue([job(2)])
        await badPersistence.flushNow()
        let recovered = await badPersistence.didFirstWriteFail
        XCTAssertFalse(recovered)
    }

    func test_failedWrite_isKeptAndSavedByTheNextFlush() async throws {
        let blocker = dir.appendingPathComponent("blocker")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: blocker)
        let target = blocker.appendingPathComponent("sub")
        let persistence = Persistence(
            dir: target,
            clock: clock,
            log: LogWriter(directory: dir.appendingPathComponent("logs"))
        )
        let notices = Locked<[String]>([])
        persistence.reportSaveFailure { sentence in
            notices.mutate { $0.append(sentence) }
        }
        persistence.saveHistory([job(1, state: .completed)])
        persistence.saveColumns(.default)
        let first = await persistence.flushNow()
        let second = await persistence.flushNow()
        XCTAssertEqual(first.count, 2)
        XCTAssertEqual(second.count, 2)
        XCTAssertEqual(notices.read { $0.count }, 2)

        try FileManager.default.removeItem(at: blocker)
        let third = await persistence.flushNow()

        XCTAssertEqual(third, [])
        XCTAssertTrue(FileManager.default.fileExists(atPath: target.appendingPathComponent("history.json").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: target.appendingPathComponent("columns.json").path))
    }
}
