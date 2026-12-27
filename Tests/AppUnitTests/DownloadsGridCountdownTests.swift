import AppKit
@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class DownloadsGridCountdownTests: XCTestCase {
    private var revision: UInt64 = 0

    private func state(_ job: JobSnapshot) -> DownloadsGridSyncState {
        revision += 1
        let store = RowStore()
        store.apply(.snapshot(QueueSnapshot(
            jobs: [job], revision: revision, queueHalt: nil, hostRateSummary: [:], isOnline: true
        )))
        return DownloadsGridSyncState(
            items: store.visibleItems,
            visibleColumns: [.title, .remark, .actions],
            columnConfig: .default,
            selectedJobIDs: [],
            selectionAnchorID: nil,
            visibleChildOrder: store.visibleChildOrder(),
            scrollToRowID: nil,
            theme: Theme(themeKind: .aurora, paletteKind: .auroraMintIris)
        )
    }

    private func remark(in controller: DownloadsGridController) -> String? {
        let table = controller.tableView
        let column = table.column(withIdentifier: DownloadsGridColumns.identifier(for: .remark))
        return (table.view(atColumn: column, row: 0, makeIfNecessary: false) as? NSTextField)?.stringValue
    }

    func test_countdownCellMovesWithoutAnEngineUpdate() async throws {
        let controller = DownloadsGridController()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 300),
            styleMask: [.borderless], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = controller.rootView
        defer { window.close() }

        let deadline = Date().addingTimeInterval(90)
        controller.sync(state(AppModelTestHelpers.jobSnapshot(state: .cooldown(until: deadline))))
        window.contentView?.layoutSubtreeIfNeeded()
        controller.tableView.layoutSubtreeIfNeeded()
        _ = controller.tableView.view(atColumn: 2, row: 0, makeIfNecessary: true)
        let first = try XCTUnwrap(remark(in: controller))
        XCTAssertTrue(first.hasPrefix("Try again in"))

        // The cell redraws once a second.
        try await pollUntil(timeout: 4) { self.remark(in: controller) != first }

        controller.sync(state(AppModelTestHelpers.jobSnapshot(state: .completed)))
        XCTAssertNil(controller.countdownTask, "the timer stops once nothing is counting down")
    }
}
