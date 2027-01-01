@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class RowStoreTests: XCTestCase {
    private var revision: UInt64 = 0

    override func setUp() {
        super.setUp()
        revision = 0
    }

    private func snap(
        _ index: Int,
        state: JobState = .queued,
        title: String? = "Clip \(0)",
        extractor: String? = nil,
        progressFraction: Double? = nil,
        kind: DownloadKind = .video(maxHeight: 1080),
        durationSeconds: Int? = nil,
        sizeBytes: Int64? = nil,
        attempt: Int = 0,
        destFolder: URL = URL(fileURLWithPath: "/tmp")
    ) -> JobSnapshot {
        JobSnapshot(
            id: UUID(uuidString: "00000000-0000-0000-0000-00000000000\(index)")!,
            url: "https://archive.org/details/\(index)",
            rateHost: RateHost(urlString: "https://archive.org/details/\(index)"),
            title: title, state: state,
            progress: progressFraction.map {
                DownloadProgress(
                    fraction: $0,
                    speedBytesPerSec: 1000,
                    etaSeconds: 5,
                    downloadedBytes: 0
                )
            },
            kind: kind, durationSeconds: durationSeconds, extractor: extractor,
            addedAt: Date(timeIntervalSince1970: TimeInterval(index)), finishedAt: nil,
            destFolder: destFolder, outputFiles: [], sizeBytes: sizeBytes,
            actualQuality: nil, attempt: attempt, cooldownUntil: nil, playerClientUsed: nil,
            playlistGroupID: nil, integrityVerdict: nil, availableActions: []
        )
    }

    private func queueSnapshot(
        _ jobs: [JobSnapshot],
        hostRateSummary: [RateHost: HostRateDisplayState] = [:]
    ) -> QueueSnapshot {
        revision += 1
        return QueueSnapshot(
            jobs: jobs, revision: revision, queueHalt: nil,
            hostRateSummary: hostRateSummary, isOnline: true
        )
    }

    private func progressEvent(_ id: Int, fraction: Double) -> QueueEvent {
        revision += 1
        let progress = DownloadProgress(
            fraction: fraction, speedBytesPerSec: 2000, etaSeconds: 3, downloadedBytes: 0
        )
        let key = UUID(uuidString: "00000000-0000-0000-0000-00000000000\(id)")!
        return .progress([key: progress], revision: revision)
    }

    func test_snapshotSequence_stableIdentities_onlyChangedFieldsMutate() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([snap(1, title: "A"), snap(2, title: "B")])))
        let first = store.rows

        store.apply(.snapshot(queueSnapshot([snap(1, title: "A2"), snap(2, title: "B")])))

        XCTAssertTrue(first[0] === store.rows[0])
        XCTAssertTrue(first[1] === store.rows[1])
        XCTAssertEqual(store.rows[0].snapshot.title, "A2")
        XCTAssertEqual(store.rows[1].recomputeCount, 1, "unchanged row not recomputed")
        XCTAssertEqual(store.rows[0].recomputeCount, 2)
    }

    func test_progressEvent_patchesProgress_keepsIdentityAndOrder() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([
            snap(1, state: .running), snap(2, state: .running)
        ])))
        let before = store.visibleRows.map(\.id)

        store.apply(progressEvent(2, fraction: 0.9))

        XCTAssertEqual(store.visibleRows.map(\.id), before)
        XCTAssertEqual(store.rows[1].snapshot.progress?.fraction, 0.9)
    }

    func test_progressInsideTheSameBucketStillRefreshesSpeedAndEta() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([snap(1, state: .running)])))
        let shown = store.visibleItems

        store.apply(progressEvent(1, fraction: 0.02))

        XCTAssertEqual(store.visibleItems, shown)
        XCTAssertFalse(store.rows[0].speedText.isEmpty)
        XCTAssertEqual(store.rows[0].etaText, "0:03")
        XCTAssertEqual(store.rows[0].snapshot.progress?.fraction, 0.02)
    }

    func test_progressSortActive_progressEventReorders() {
        var config = ColumnConfig.default
        config.sortColumn = .progress
        config.sortDirection = .descending
        let store = RowStore(columnConfig: config)
        store.apply(.snapshot(queueSnapshot([
            snap(1, state: .running, progressFraction: 0.1),
            snap(2, state: .running, progressFraction: 0.2)
        ])))
        XCTAssertEqual(store.visibleRows.map { String($0.id.uuidString.suffix(1)) }, ["2", "1"])

        for _ in 1 ... 6 {
            store.apply(progressEvent(1, fraction: 0.95))
        }
        XCTAssertEqual(store.visibleRows.map { String($0.id.uuidString.suffix(1)) }, ["1", "2"])
    }

    func test_chipFilter_plusColumnFilter_plusSort_composeInVisibleRows() {
        var config = ColumnConfig.default
        config.sortColumn = .addedAt
        config.sortDirection = .ascending
        config.columnFilters = [.type: ["Video"]]
        let store = RowStore(columnConfig: config)
        store.apply(.snapshot(queueSnapshot([
            snap(1, state: .running, kind: .video(maxHeight: 720)),
            snap(2, state: .completed, kind: .audio(format: .mp3)),
            snap(3, state: .running, kind: .video(maxHeight: 1080))
        ])))
        store.activeChip = .downloading

        XCTAssertEqual(store.visibleRows.map { String($0.id.uuidString.suffix(1)) }, ["1", "3"])
    }

    func test_downloadingChipDropsAJobWhenItCompletesWithoutChangingTheChip() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([
            snap(1, state: .running, progressFraction: 0.4),
            snap(2, state: .running, progressFraction: 0.2)
        ])))
        store.activeChip = .downloading
        XCTAssertEqual(store.visibleRows.map { String($0.id.uuidString.suffix(1)) }, ["2", "1"])

        store.apply(.snapshot(queueSnapshot([
            snap(1, state: .completed, progressFraction: 1),
            snap(2, state: .running, progressFraction: 0.2)
        ])))

        XCTAssertEqual(store.activeChip, .downloading)
        XCTAssertEqual(store.visibleRows.map { String($0.id.uuidString.suffix(1)) }, ["2"])
        XCTAssertEqual(store.chipCounts.downloading, 1)
        XCTAssertEqual(store.chipCounts.done, 1)
    }

    func test_revisionRisesOnProgressWithoutRecompute() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([snap(1, state: .running, progressFraction: 0.2)])))
        let before = store.revision

        store.apply(progressEvent(1, fraction: 0.21))

        XCTAssertGreaterThan(store.revision, before)
    }

    func test_chipCounts_correct() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([
            snap(1, state: .running),
            snap(2, state: .completed),
            snap(3, state: .failed(.networkDown)),
            snap(4, state: .cooldown(until: .init())),
            snap(5, state: .cancelled)
        ])))

        XCTAssertEqual(store.chipCounts.all, 5)
        XCTAssertEqual(store.chipCounts.downloading, 2)
        XCTAssertEqual(store.chipCounts.done, 1)
        XCTAssertEqual(store.chipCounts.inactive, 2)
    }

    func test_resync_rebuildsFromSnapshot() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([snap(1), snap(2), snap(3)])))
        XCTAssertEqual(store.rows.count, 3)

        store.resync(queueSnapshot([snap(9)]))
        XCTAssertEqual(store.rows.map { String($0.id.uuidString.suffix(1)) }, ["9"])
    }

    func test_siteLabel_emDashPreProbe_extractorLabelAfter() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([snap(1, extractor: nil)])))
        XCTAssertEqual(store.rows[0].siteLabel, "—")

        store.apply(.snapshot(queueSnapshot([snap(1, extractor: "youtube")])))
        XCTAssertEqual(store.rows[0].siteLabel, "YouTube")
    }

    func test_queueBadge_isOneBasedPositionForQueuedRows() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([
            snap(1, state: .running),
            snap(2, state: .queued),
            snap(3, state: .queued)
        ])))

        XCTAssertNil(store.rows[0].queueBadge)
        XCTAssertEqual(store.rows[1].queueBadge, "#1")
        XCTAssertEqual(store.rows[2].queueBadge, "#2")
    }

    func test_hostRateSummaryReachesRowModelRemark_statusStaysQueued() {
        let store = RowStore()
        let job = snap(1, state: .queued)
        let cooling = HostRateDisplayState(
            state: .cooldown(until: Date().addingTimeInterval(60), strikes: 1),
            lastErrorKey: "rate_limited",
            concurrencyReducedToOne: true
        )
        store.apply(.snapshot(queueSnapshot(
            [job],
            hostRateSummary: [job.rateHost: cooling]
        )))
        XCTAssertEqual(store.rows.first?.statusText, "Queued")
        XCTAssertTrue(store.rows.first?.remarkText.hasPrefix("Try again in") ?? false)
        XCTAssertNotNil(store.rows.first?.hostCooldownDeadline)
    }

    private func destinationStore(filter: [String] = []) -> RowStore {
        var config = ColumnConfig.default
        config.columnFilters = filter.isEmpty ? [:] : [.destination: filter]
        let store = RowStore(columnConfig: config)
        store.apply(.snapshot(queueSnapshot([
            snap(1, destFolder: URL(fileURLWithPath: "/Users/me/Downloads")),
            snap(2, destFolder: URL(fileURLWithPath: "/tmp/Downloads")),
            snap(3, destFolder: URL(fileURLWithPath: "/tmp/Other"))
        ])))
        return store
    }

    func test_destinationColumnFilter_keepsSameNamedFoldersApart() {
        let store = destinationStore(filter: ["/tmp/Downloads"])
        XCTAssertEqual(store.visibleRows.map { String($0.id.uuidString.suffix(1)) }, ["2"])
    }

    func test_destinationChoices_labelByNameAndAddPathOnlyOnClash() {
        let choices = destinationStore().filterChoices(for: .destination)
        XCTAssertEqual(choices.count, 3)
        XCTAssertEqual(choices.first { $0.value == "/tmp/Other" }?.label, "Other")
        let clashing = choices.filter { $0.value.hasSuffix("/Downloads") }
        XCTAssertEqual(Set(clashing.map(\.label)).count, 2)
        XCTAssertTrue(clashing.allSatisfy { $0.label.hasSuffix("/Downloads") && $0.label != "Downloads" })
    }
}
