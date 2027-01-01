@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class RowStoreSortHoldTests: XCTestCase {
    private var revision: UInt64 = 0

    override func setUp() {
        super.setUp()
        revision = 0
    }

    func test_progressSortHoldsOrderForFiveUpdates() {
        let store = progressSorted()

        for _ in 1 ... 5 {
            store.apply(progress(1, 0.95))
            XCTAssertEqual(order(store), ["2", "1"])
        }
    }

    func test_stateChangeReordersAtOnce() {
        let store = progressSorted()
        store.apply(progress(1, 0.95))

        store.apply(.snapshot(queueSnapshot([
            job(1, fraction: 0.95),
            job(2, state: .paused, fraction: 0.2)
        ])))

        XCTAssertEqual(order(store), ["1", "2"])
    }

    func test_snapshotWithNoStateChangeKeepsTheOrder() {
        let store = progressSorted()

        store.apply(.snapshot(queueSnapshot([job(1, fraction: 0.95), job(2, fraction: 0.2)])))

        XCTAssertEqual(order(store), ["2", "1"])
    }

    func test_speedAndRemarkHeadersDoNotSort() {
        XCTAssertFalse(ColumnID.speed.supportsSort)
        XCTAssertFalse(ColumnID.remark.supportsSort)
        XCTAssertTrue(ColumnID.progress.supportsSort)
    }

    func test_savedSpeedSortShowsNewestFirst() {
        let store = RowStore(columnConfig: ColumnConfig(sortColumn: .speed, sortDirection: .ascending))

        store.apply(.snapshot(queueSnapshot([job(1, fraction: 0.1), job(2, fraction: 0.2)])))

        XCTAssertNil(store.columnConfig.sortColumn)
        XCTAssertEqual(order(store), ["2", "1"])
    }

    func test_playlistsKeepTheirPlaceBetweenReorders() {
        let first = UUID()
        let second = UUID()
        let store = RowStore(columnConfig: ColumnConfig(sortColumn: .progress, sortDirection: .descending))
        store.applyGroups([first, second].map { id in
            PersistedPlaylistGroup(
                id: id, title: "List", sourceURL: "https://archive.org/details/list", isCollapsed: false
            )
        })
        store.apply(.snapshot(queueSnapshot([
            job(1, fraction: 0.1, playlist: first),
            job(2, fraction: 0.2, playlist: second)
        ])))
        XCTAssertEqual(store.groups.map(\.id), [second, first])

        store.apply(progress(1, 0.95))

        XCTAssertEqual(store.groups.map(\.id), [second, first])
        // A playlist bar moves in 10% steps.
        XCTAssertEqual(store.groups.last?.rollupFraction ?? 0, 0.9, accuracy: 0.0001)
    }

    private func progressSorted() -> RowStore {
        let store = RowStore(columnConfig: ColumnConfig(sortColumn: .progress, sortDirection: .descending))
        store.apply(.snapshot(queueSnapshot([job(1, fraction: 0.1), job(2, fraction: 0.2)])))
        XCTAssertEqual(order(store), ["2", "1"])
        return store
    }

    private func order(_ store: RowStore) -> [String] {
        store.visibleRows.map { String($0.id.uuidString.suffix(1)) }
    }

    private func jobID(_ index: Int) -> UUID {
        UUID(uuidString: "00000000-0000-0000-0000-00000000000\(index)")!
    }

    private func job(
        _ index: Int,
        state: JobState = .running,
        fraction: Double,
        playlist: UUID? = nil
    ) -> JobSnapshot {
        let url = "https://archive.org/details/\(index)"
        return JobSnapshot(
            id: jobID(index), url: url, rateHost: RateHost(urlString: url), title: "Clip \(index)",
            state: state, progress: download(fraction), kind: .video(maxHeight: 1080),
            durationSeconds: nil, extractor: nil,
            addedAt: Date(timeIntervalSince1970: TimeInterval(index)), finishedAt: nil,
            destFolder: URL(fileURLWithPath: "/tmp"), outputFiles: [], sizeBytes: nil,
            actualQuality: nil, attempt: 0, cooldownUntil: nil, playerClientUsed: nil,
            playlistGroupID: playlist, integrityVerdict: nil, availableActions: []
        )
    }

    private func download(_ fraction: Double) -> DownloadProgress {
        DownloadProgress(fraction: fraction, speedBytesPerSec: 1000, etaSeconds: 5, downloadedBytes: 0)
    }

    private func queueSnapshot(_ jobs: [JobSnapshot]) -> QueueSnapshot {
        revision += 1
        return QueueSnapshot(
            jobs: jobs, revision: revision, queueHalt: nil, hostRateSummary: [:], isOnline: true
        )
    }

    private func progress(_ index: Int, _ fraction: Double) -> QueueEvent {
        revision += 1
        return .progress([jobID(index): download(fraction)], revision: revision)
    }
}
