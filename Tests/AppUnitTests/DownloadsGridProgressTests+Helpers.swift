import AppKit
@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
extension DownloadsGridProgressTests {
    func playlistStore(_ jobs: [JobSnapshot]) -> RowStore {
        let store = RowStore()
        store.applyGroups([PersistedPlaylistGroup(
            id: groupID, title: "List", sourceURL: "https://archive.org/details/list", isCollapsed: false
        )])
        store.apply(.snapshot(queueSnapshot(jobs)))
        return store
    }

    func playlistJob(_ index: Int, fraction: Double) -> JobSnapshot {
        job(index, state: .running, fraction: fraction, playlist: groupID)
    }

    func cells(in controller: DownloadsGridController, row: Int) -> [NSView] {
        (0 ..< controller.tableView.numberOfColumns).compactMap {
            controller.tableView.view(atColumn: $0, row: row, makeIfNecessary: false)
        }
    }

    func tick(in controller: DownloadsGridController, row: Int) -> String? {
        (controller.tableView.view(atColumn: 0, row: row, makeIfNecessary: false) as? NSTextField)?.stringValue
    }

    func text(_ columnID: ColumnID, in controller: DownloadsGridController, row: Int) -> String? {
        let column = controller.tableView.column(withIdentifier: DownloadsGridColumns.identifier(for: columnID))
        let cell = controller.tableView.view(atColumn: column, row: row, makeIfNecessary: false)
        return (cell as? NSTextField)?.stringValue
    }

    var statusColumns: [ColumnID] {
        [.title, .status, .progress, .speed, .eta, .size, .actions]
    }

    func hostedGrid() -> (controller: DownloadsGridController, window: NSWindow) {
        let controller = DownloadsGridController()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 320),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = controller.rootView
        return (controller, window)
    }

    func layout(_ hosted: (controller: DownloadsGridController, window: NSWindow)) {
        hosted.window.contentView?.layoutSubtreeIfNeeded()
        hosted.controller.tableView.layoutSubtreeIfNeeded()
        for row in 0 ..< hosted.controller.tableView.numberOfRows {
            for column in 0 ..< hosted.controller.tableView.numberOfColumns {
                _ = hosted.controller.tableView.view(atColumn: column, row: row, makeIfNecessary: true)
            }
        }
    }

    func syncState(
        _ store: RowStore,
        columns: [ColumnID] = ColumnConfig.default.orderedVisibleColumns()
    ) -> DownloadsGridSyncState {
        var config = ColumnConfig.default
        config.visibleColumns = columns
        return DownloadsGridSyncState(
            items: store.visibleItems,
            visibleColumns: columns,
            columnConfig: config,
            selectedJobIDs: store.selectedJobIDs,
            selectionAnchorID: store.selectionAnchorID,
            visibleChildOrder: store.visibleChildOrder(),
            scrollToRowID: nil,
            theme: Theme(themeKind: .aurora, paletteKind: .auroraMintIris)
        )
    }

    func runningJob(_ index: Int, fraction: Double) -> JobSnapshot {
        job(index, state: .running, fraction: fraction)
    }

    func completedJob(_ index: Int) -> JobSnapshot {
        job(index, state: .completed, fraction: 1)
    }

    func job(
        _ index: Int,
        state: JobState,
        fraction: Double,
        client: String? = nil,
        playlist: UUID? = nil
    ) -> JobSnapshot {
        let url = "https://archive.org/details/\(index)"
        return JobSnapshot(
            id: jobID(index),
            url: url,
            rateHost: RateHost(urlString: url),
            title: "Clip \(index)",
            state: state,
            progress: DownloadProgress(
                fraction: fraction,
                speedBytesPerSec: state == .completed ? nil : 2000,
                etaSeconds: state == .completed ? nil : 8,
                downloadedBytes: 0
            ),
            kind: .video(maxHeight: 1080),
            durationSeconds: 10,
            extractor: nil,
            addedAt: Date(timeIntervalSince1970: TimeInterval(index)),
            finishedAt: state == .completed ? Date(timeIntervalSince1970: 100) : nil,
            destFolder: URL(fileURLWithPath: "/tmp"),
            outputFiles: [],
            sizeBytes: 1000,
            actualQuality: nil,
            attempt: 0,
            cooldownUntil: nil,
            playerClientUsed: client,
            playlistGroupID: playlist,
            integrityVerdict: nil,
            availableActions: DownloadEngine.availableActions(for: state)
        )
    }

    func queueSnapshot(_ jobs: [JobSnapshot]) -> QueueSnapshot {
        revision += 1
        return QueueSnapshot(
            jobs: jobs,
            revision: revision,
            queueHalt: nil,
            hostRateSummary: [:],
            isOnline: true
        )
    }

    func progressEvent(_ index: Int, fraction: Double) -> QueueEvent {
        revision += 1
        return .progress(
            [jobID(index): DownloadProgress(
                fraction: fraction,
                speedBytesPerSec: 4000,
                etaSeconds: 3,
                downloadedBytes: 10
            )],
            revision: revision
        )
    }

    func jobID(_ index: Int) -> UUID {
        UUID(uuidString: "00000000-0000-0000-0000-00000000000\(index)")!
    }

    func actionsCell(in controller: DownloadsGridController, row: Int) -> GridActionsCellView? {
        let column = controller.tableView.column(
            withIdentifier: DownloadsGridColumns.identifier(for: .actions)
        )
        return controller.tableView.view(
            atColumn: column,
            row: row,
            makeIfNecessary: false
        ) as? GridActionsCellView
    }

    func visibleButton(in cell: GridActionsCellView, labeled label: String) -> NSButton? {
        subviewsRecursive(cell).compactMap { $0 as? NSButton }.first {
            !$0.isHidden && $0.accessibilityLabel() == label
        }
    }

    func statusText(in controller: DownloadsGridController, row: Int) -> String? {
        let column = controller.tableView.column(
            withIdentifier: DownloadsGridColumns.identifier(for: .status)
        )
        let cell = controller.tableView.view(atColumn: column, row: row, makeIfNecessary: false)
        return cell.flatMap { subviewsRecursive($0).compactMap { $0 as? NSTextField }.first?.stringValue }
    }

    func speedText(in controller: DownloadsGridController, row: Int) -> String? {
        text(.speed, in: controller, row: row)
    }

    func subviewsRecursive(_ view: NSView) -> [NSView] {
        view.subviews + view.subviews.flatMap { subviewsRecursive($0) }
    }
}
