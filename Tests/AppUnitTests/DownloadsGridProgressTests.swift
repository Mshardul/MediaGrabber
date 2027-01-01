import AppKit
@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class DownloadsGridProgressTests: XCTestCase {
    var revision: UInt64 = 0

    func test_progressUpdateKeepsRowAndActionViews() throws {
        let hosted = hostedGrid()
        defer { hosted.window.close() }

        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([runningJob(1, fraction: 0.2)])))
        hosted.controller.sync(syncState(store))
        layout(hosted)

        let rowView = try XCTUnwrap(hosted.controller.tableView.rowView(atRow: 0, makeIfNecessary: false))
        let actions = try XCTUnwrap(actionsCell(in: hosted.controller, row: 0))
        let pause = try XCTUnwrap(visibleButton(in: actions, labeled: "Pause"))

        store.apply(progressEvent(1, fraction: 0.55))
        hosted.controller.sync(syncState(store))
        layout(hosted)

        XCTAssertTrue(
            hosted.controller.tableView.rowView(atRow: 0, makeIfNecessary: false) === rowView
        )
        XCTAssertTrue(actionsCell(in: hosted.controller, row: 0) === actions)
        XCTAssertTrue(visibleButton(in: actions, labeled: "Pause") === pause)
        XCTAssertEqual(speedText(in: hosted.controller, row: 0), store.rows[0].speedText)
    }

    func test_finishingADownloadLeavesDownloadingAndUpdatesPaint() throws {
        let hosted = hostedGrid()
        defer { hosted.window.close() }

        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([
            runningJob(1, fraction: 0.4),
            runningJob(2, fraction: 0.1)
        ])))
        store.activeChip = .downloading
        hosted.controller.sync(syncState(store, columns: statusColumns))
        layout(hosted)

        let remainingRow = try XCTUnwrap(
            hosted.controller.tableView.rowView(atRow: 0, makeIfNecessary: false)
        )
        XCTAssertEqual(hosted.controller.tableView.numberOfRows, 2)
        XCTAssertEqual(statusText(in: hosted.controller, row: 1), "Downloading")
        XCTAssertNotNil(
            try visibleButton(in: XCTUnwrap(actionsCell(in: hosted.controller, row: 1)), labeled: "Pause")
        )

        store.apply(.snapshot(queueSnapshot([
            completedJob(1),
            runningJob(2, fraction: 0.1)
        ])))
        hosted.controller.sync(syncState(store, columns: statusColumns))
        layout(hosted)

        XCTAssertEqual(store.activeChip, .downloading)
        XCTAssertEqual(hosted.controller.tableView.numberOfRows, 1)
        XCTAssertEqual(hosted.controller.items.map(\.id), store.visibleItems.map(\.id))
        XCTAssertTrue(
            hosted.controller.tableView.rowView(atRow: 0, makeIfNecessary: false) === remainingRow
        )
        XCTAssertEqual(statusText(in: hosted.controller, row: 0), "Downloading")
        XCTAssertNotNil(
            try visibleButton(in: XCTUnwrap(actionsCell(in: hosted.controller, row: 0)), labeled: "Pause")
        )
    }

    func test_finishOnAllUpdatesStatusAndActionsWithoutDroppingTheRow() throws {
        let hosted = hostedGrid()
        defer { hosted.window.close() }

        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([runningJob(1, fraction: 0.4)])))
        hosted.controller.sync(syncState(store, columns: statusColumns))
        layout(hosted)

        store.apply(.snapshot(queueSnapshot([completedJob(1)])))
        hosted.controller.sync(syncState(store, columns: statusColumns))
        layout(hosted)

        XCTAssertEqual(hosted.controller.tableView.numberOfRows, 1)
        XCTAssertEqual(statusText(in: hosted.controller, row: 0), "Saved")
        let actions = try XCTUnwrap(actionsCell(in: hosted.controller, row: 0))
        XCTAssertNil(visibleButton(in: actions, labeled: "Pause"))
        XCTAssertNotNil(visibleButton(in: actions, labeled: "Reveal in Finder"))
    }

    func test_checkboxTickFollowsSelection() {
        let hosted = hostedGrid()
        defer { hosted.window.close() }

        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([runningJob(1, fraction: 0.2)])))
        hosted.controller.sync(syncState(store))
        layout(hosted)
        XCTAssertEqual(tick(in: hosted.controller, row: 0), "☐")

        store.setSelectedJobIDs([jobID(1)], anchor: jobID(1))
        hosted.controller.sync(syncState(store))

        XCTAssertEqual(tick(in: hosted.controller, row: 0), "☑")
    }

    func test_collapseAfterInsertAboveHitsTheSamePlaylist() throws {
        let hosted = hostedGrid()
        defer { hosted.window.close() }
        var collapsed: [UUID] = []
        hosted.controller.onTogglePlaylistGroupCollapsed = { id, _ in collapsed.append(id) }

        let store = playlistStore([playlistJob(1, fraction: 0.2)])
        hosted.controller.sync(syncState(store))
        layout(hosted)

        store.apply(.snapshot(queueSnapshot([playlistJob(1, fraction: 0.2), runningJob(2, fraction: 0.1)])))
        hosted.controller.sync(syncState(store))
        layout(hosted)

        let header = try XCTUnwrap(hosted.controller.items.firstIndex { $0.id.hasPrefix("g-") })
        XCTAssertEqual(header, 1)
        let disclosure = hosted.controller.tableView.view(atColumn: 0, row: header, makeIfNecessary: false)
        try XCTUnwrap(disclosure as? NSButton).performClick(nil)

        XCTAssertEqual(collapsed, [groupID])
    }

    func test_clientColumnUpdatesWhileRunning() {
        let hosted = hostedGrid()
        defer { hosted.window.close() }
        let columns: [ColumnID] = [.title, .clientUsed, .actions]

        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([runningJob(1, fraction: 0.2)])))
        hosted.controller.sync(syncState(store, columns: columns))
        layout(hosted)

        store.apply(.snapshot(queueSnapshot([job(1, state: .running, fraction: 0.2, client: "tv_simply")])))
        hosted.controller.sync(syncState(store, columns: columns))

        XCTAssertEqual(text(.clientUsed, in: hosted.controller, row: 0), "tv_simply")
    }

    func test_speedChangeKeepsPlaylistHeaderViews() throws {
        let hosted = hostedGrid()
        defer { hosted.window.close() }

        let store = playlistStore([playlistJob(1, fraction: 0.2)])
        hosted.controller.sync(syncState(store))
        layout(hosted)
        let before = cells(in: hosted.controller, row: 0)

        store.apply(progressEvent(1, fraction: 0.2))
        hosted.controller.sync(syncState(store))
        layout(hosted)

        let after = cells(in: hosted.controller, row: 0)
        XCTAssertEqual(before.count, after.count)
        XCTAssertTrue(zip(before, after).allSatisfy { $0 === $1 })
        let title = try XCTUnwrap(after.compactMap { $0 as? GridGroupTitleCellView }.first)
        XCTAssertTrue(subviewsRecursive(title).contains { ($0 as? NSTextField)?.stringValue == "1 items · 0 done" })
    }

    func test_keyboardFocusStaysWithItsRowAfterInsert() throws {
        let hosted = hostedGrid()
        defer { hosted.window.close() }

        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([runningJob(1, fraction: 0.2)])))
        hosted.controller.sync(syncState(store))
        layout(hosted)
        hosted.controller.moveKeyboardFocus(delta: 1, extending: false)

        store.apply(.snapshot(queueSnapshot([runningJob(1, fraction: 0.2), runningJob(2, fraction: 0.1)])))
        hosted.controller.sync(syncState(store))
        layout(hosted)

        XCTAssertEqual(hosted.controller.keyboardFocusRow, 1)
        let focused = try XCTUnwrap(
            hosted.controller.tableView.rowView(atRow: 1, makeIfNecessary: false) as? GridRowView
        )
        XCTAssertTrue(focused.isKeyboardFocused)
    }

    func test_progressTickDoesNotReapplySelection() {
        let hosted = hostedGrid()
        defer { hosted.window.close() }

        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([runningJob(1, fraction: 0.2)])))
        store.setSelectedJobIDs([jobID(1)], anchor: jobID(1))
        hosted.controller.sync(syncState(store))
        layout(hosted)
        var changes = 0
        let observer = NotificationCenter.default.addObserver(
            forName: NSTableView.selectionDidChangeNotification,
            object: hosted.controller.tableView,
            queue: nil
        ) { _ in changes += 1 }
        defer { NotificationCenter.default.removeObserver(observer) }

        store.apply(progressEvent(1, fraction: 0.3))
        hosted.controller.sync(syncState(store))

        XCTAssertEqual(changes, 0)
        XCTAssertEqual(hosted.controller.tableView.selectedRowIndexes, [0])
    }

    func test_draggedRowStaysTheSameDownloadAfterInsert() throws {
        let hosted = hostedGrid()
        defer { hosted.window.close() }

        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([runningJob(1, fraction: 0.2)])))
        hosted.controller.sync(syncState(store))
        let written = try XCTUnwrap(
            hosted.controller.tableView(hosted.controller.tableView, pasteboardWriterForRow: 0) as? NSPasteboardItem
        )

        store.apply(.snapshot(queueSnapshot([runningJob(1, fraction: 0.2), runningJob(2, fraction: 0.1)])))
        hosted.controller.sync(syncState(store))

        XCTAssertEqual(
            hosted.controller.rowIndex(ofDragged: written.string(forType: DownloadsGridController.rowDragType)),
            1
        )
    }

    let groupID = UUID()
}
