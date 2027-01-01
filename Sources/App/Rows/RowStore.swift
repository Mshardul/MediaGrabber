import Foundation
import GrabberKit
import Observation

enum FilterChip: String, CaseIterable {
    case all, downloading, done, inactive

    var icon: IconKind {
        switch self {
        case .all: .railAll
        case .downloading: .railDownloading
        case .done: .railDone
        case .inactive: .railInactive
        }
    }
}

struct ChipCounts: Equatable {
    var all = 0
    var downloading = 0
    var done = 0
    var inactive = 0
}

enum VisibleItem: Equatable, Identifiable {
    case header(PlaylistGroup)
    case child(RowModel)

    var id: String {
        switch self {
        case let .header(group): "g-\(group.id)"
        case let .child(row): "j-\(row.id)"
        }
    }

    static func == (lhs: VisibleItem, rhs: VisibleItem) -> Bool {
        switch (lhs, rhs) {
        case let (.header(left), .header(right)):
            left == right
        case let (.child(left), .child(right)):
            left.id == right.id
        default:
            false
        }
    }
}

struct PlaylistGroup: Identifiable, Equatable {
    let id: UUID
    let title: String
    let totalCount: Int
    let completedCount: Int
    let failedCount: Int
    let restartableCount: Int
    let runningCount: Int
    let cancellableCount: Int
    let rollupFraction: Double
    let speedBytesPerSec: Double
    let etaSeconds: Int?
    let sizeBytes: Int64?
    let durationSeconds: Int?
    let addedAt: Date
    let finishedAt: Date?
    let siteLabel: String
    let typeLabel: String
    let qualityLabel: String
    let destinationLabel: String
    let clientUsedLabel: String
    let attempt: Int
    let statusText: String
    var isCollapsed: Bool
}

@MainActor
@Observable
final class RowStore {
    private(set) var rows: [RowModel] = []
    private(set) var visibleRows: [RowModel] = []
    var visibleItems: [VisibleItem] = []
    var groups: [PlaylistGroup] = []
    private(set) var chipCounts = ChipCounts()

    var activeChip: FilterChip = .all {
        didSet {
            releaseHeldOrder()
            recomputeVisible()
        }
    }

    var columnConfig: ColumnConfig
    private var modelsByID: [UUID: RowModel] = [:]
    var groupRegistry: [UUID: PersistedPlaylistGroup] = [:]
    var groupSnapshots: [UUID: PlaylistGroupSnapshot] = [:]
    var localCollapsed: [UUID: Bool] = [:]
    private var progressBuckets: [UUID: Int] = [:]
    private(set) var lastRevision: UInt64 = 0
    // Rows change in place, so the grid needs this to learn that something changed.
    private(set) var revision: UInt64 = 0
    var selectedJobIDs: Set<UUID> = []
    var selectionAnchorID: UUID?
    var manualOrder: [UUID]?
    // Progress and ETA change constantly, so their sort reads these until the next re-order.
    @ObservationIgnored private var heldSortKeys: [UUID: Double?] = [:]
    private var progressSinceReorder = 0

    init(columnConfig: ColumnConfig = .default) {
        self.columnConfig = columnConfig
    }

    func setColumnConfig(_ config: ColumnConfig) {
        columnConfig = config
        if config.sortColumn != nil {
            manualOrder = nil
        }
        releaseHeldOrder()
        recomputeVisible()
    }

    // Live Preferences.maxAutoRetries forwarded to RowModel; defaulted so RowStore stays Preferences-free.
    private var maxAutoRetries = 5

    // MARK: - Event ingestion

    func apply(_ event: QueueEvent, maxAutoRetries: Int = 5) {
        self.maxAutoRetries = maxAutoRetries
        switch event {
        case let .snapshot(snapshot):
            applySnapshot(snapshot)
        case let .progress(delta, revision):
            guard revision >= lastRevision else { return }
            lastRevision = revision
            for (id, progress) in delta {
                modelsByID[id]?.patchProgress(fraction: progress)
            }
            self.revision &+= 1
            progressSinceReorder += 1
            if progressSinceReorder == 6 {
                releaseHeldOrder()
            }
            if sortIsProgressLike || delta.keys.contains(where: progressBucketChanged) {
                recomputeVisible()
            }
        }
    }

    func resync(_ snapshot: QueueSnapshot, maxAutoRetries: Int = 5) {
        self.maxAutoRetries = maxAutoRetries
        modelsByID.removeAll()
        rows = []
        applySnapshot(snapshot)
    }

    private func applySnapshot(_ snapshot: QueueSnapshot) {
        guard snapshot.revision >= lastRevision else { return }
        lastRevision = snapshot.revision

        let incomingIDs = Set(snapshot.jobs.map(\.id))
        let statesBefore = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0.snapshot.state) })
        if statesBefore != Dictionary(uniqueKeysWithValues: snapshot.jobs.map { ($0.id, $0.state) }) {
            releaseHeldOrder()
        }
        modelsByID = modelsByID.filter { incomingIDs.contains($0.key) }

        var newRows: [RowModel] = []
        newRows.reserveCapacity(snapshot.jobs.count)

        let summary = snapshot.hostRateSummary
        var queuePosition = 0
        for job in snapshot.jobs {
            appendRow(
                for: job,
                context: SnapshotContext(summary: summary, shieldStatus: snapshot.shieldStatus),
                queuePosition: &queuePosition,
                rows: &newRows
            )
        }

        rows = newRows
        pruneProgressBuckets(keeping: incomingIDs)
        for job in snapshot.jobs {
            progressBuckets[job.id] = Self.progressBucket(for: job)
        }
        recomputeChipCounts()
        if manualOrder != nil {
            reconcileManualOrderWithRows()
        }
        recomputeVisible()
    }

    private struct SnapshotContext {
        let summary: [RateHost: HostRateDisplayState]
        let shieldStatus: ShieldStatus
    }

    private func appendRow(
        for job: JobSnapshot,
        context: SnapshotContext,
        queuePosition: inout Int,
        rows newRows: inout [RowModel]
    ) {
        let position = nextQueuePosition(for: job, queuePosition: &queuePosition)
        let rate = context.summary[job.rateHost]
        if let existing = modelsByID[job.id] {
            existing.patch(
                job,
                queuePosition: position,
                maxAutoRetries: maxAutoRetries,
                rate: rate,
                shieldStatus: context.shieldStatus
            )
            newRows.append(existing)
        } else {
            appendNewRow(job, position: position, rate: rate, shieldStatus: context.shieldStatus, rows: &newRows)
        }
    }

    private func appendNewRow(
        _ job: JobSnapshot,
        position: Int?,
        rate: HostRateDisplayState?,
        shieldStatus: ShieldStatus,
        rows newRows: inout [RowModel]
    ) {
        let model = RowModel(
            job,
            queuePosition: position,
            maxAutoRetries: maxAutoRetries,
            rate: rate,
            shieldStatus: shieldStatus
        )
        modelsByID[job.id] = model
        newRows.append(model)
    }

    private func nextQueuePosition(for job: JobSnapshot, queuePosition: inout Int) -> Int? {
        guard job.state == .queued else { return nil }
        queuePosition += 1
        return queuePosition
    }

    // MARK: - Derived state

    private var sortIsProgressLike: Bool {
        switch columnConfig.sortColumn {
        case .progress, .eta, .size: true
        default: false
        }
    }

    func orderingKey(_ id: UUID, column: ColumnID, current: Double?) -> Double? {
        guard column == .progress || column == .eta else { return current }
        if let held = heldSortKeys[id] {
            return held
        }
        heldSortKeys[id] = current
        return current
    }

    private func releaseHeldOrder() {
        heldSortKeys = [:]
        progressSinceReorder = 0
    }

    private func recomputeChipCounts() {
        var counts = ChipCounts()
        for row in rows {
            counts.all += 1
            switch row.snapshot.state {
            case .probing, .running, .queued, .paused, .waitingForNetwork, .cooldown, .awaitingNameChoice:
                counts.downloading += 1
            case .completed:
                counts.done += 1
            case .failed, .cancelled:
                counts.inactive += 1
            }
        }
        chipCounts = counts
    }

    func recomputeVisible() {
        let filtered = rows.filter(passesChip).filter(passesColumnFilters)
        visibleRows = sorted(filtered)
        recomputeVisibleItems(filtered: filtered)
        revision &+= 1
    }

    private func sorted(_ input: [RowModel]) -> [RowModel] {
        if let column = columnConfig.sortColumn {
            let ascending = columnConfig.sortDirection != .descending
            return input.sorted { lhs, rhs in
                let left = orderingKey(lhs.id, column: column, current: sortKey(lhs, column: column))
                let right = orderingKey(rhs.id, column: column, current: sortKey(rhs, column: column))
                switch (left, right) {
                case let (leftValue?, rightValue?):
                    return ascending ? leftValue < rightValue : leftValue > rightValue
                case (nil, _?):
                    return false
                case (_?, nil):
                    return true
                case (nil, nil):
                    return false
                }
            }
        }
        if let order = manualOrder {
            let rank = Dictionary(uniqueKeysWithValues: order.enumerated().map { ($1, $0) })
            return input.sorted { (rank[$0.id] ?? Int.max) < (rank[$1.id] ?? Int.max) }
        }
        return input.sorted { $0.snapshot.addedAt > $1.snapshot.addedAt }
    }

    // Freezes the order on screen, so dropping the sort does not shuffle the rows under a drag.
    func keepSortedOrderAsManual() {
        manualOrder = displayOrder()
    }

    private func progressBucketChanged(id: UUID) -> Bool {
        guard let row = modelsByID[id] else { return false }
        let next = Self.progressBucket(for: row.snapshot)
        defer { progressBuckets[id] = next }
        return progressBuckets[id] != next
    }

    private func pruneProgressBuckets(keeping ids: Set<UUID>) {
        progressBuckets = progressBuckets.filter { ids.contains($0.key) }
    }
}
