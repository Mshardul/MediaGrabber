@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class GridCellPresenterTests: XCTestCase {
    private let id = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    private let start = Date(timeIntervalSince1970: 1000)

    func test_checkboxFollowsSelection() {
        let item = VisibleItem.child(row(state: .running))

        XCTAssertEqual(
            content(item, .selection, selected: [id]),
            .checkbox(jobID: id, selected: true)
        )
        XCTAssertEqual(content(item, .selection), .checkbox(jobID: id, selected: false))
    }

    func test_clientColumnShowsThePlayerClient() {
        let item = VisibleItem.child(row(state: .running, client: "tv_simply"))

        XCTAssertEqual(content(item, .data(.clientUsed)), .text("tv_simply", toolTip: nil))
    }

    func test_groupTitleIgnoresSpeedAndEta() {
        let slow = VisibleItem.header(group(speed: 100, eta: 90))
        let fast = VisibleItem.header(group(speed: 900, eta: 10))

        for column in [GridColumn.selection] + ColumnID.allCases.map(GridColumn.data) {
            XCTAssertEqual(content(slow, column), content(fast, column), "\(column)")
        }
    }

    func test_stoppedAndRunningProgressDiffer() {
        let paused = VisibleItem.child(row(state: .paused))
        let running = VisibleItem.child(row(state: .running))

        XCTAssertNotEqual(content(paused, .data(.progress)), content(running, .data(.progress)))
    }

    func test_countdownRemarkUsesContextTime() {
        let item = VisibleItem.child(row(state: .cooldown(until: start.addingTimeInterval(60))))

        XCTAssertNotEqual(
            content(item, .data(.status), now: start),
            content(item, .data(.status), now: start.addingTimeInterval(5))
        )
    }

    private func content(
        _ item: VisibleItem,
        _ column: GridColumn,
        selected: Set<UUID> = [],
        now: Date? = nil
    ) -> CellContent {
        GridCellPresenter.content(
            for: item,
            column: column,
            context: PresentationContext(selectedJobIDs: selected, showThumbnail: false, now: now ?? start)
        )
    }

    private func row(state: JobState, client: String? = nil) -> RowModel {
        let url = "https://archive.org/details/1"
        return RowModel(
            JobSnapshot(
                id: id, url: url, rateHost: RateHost(urlString: url), title: "Clip", state: state,
                progress: DownloadProgress(
                    fraction: 0.4, speedBytesPerSec: 1000, etaSeconds: 5, downloadedBytes: 0
                ),
                kind: .video(maxHeight: 1080), durationSeconds: nil, extractor: nil,
                addedAt: start, finishedAt: nil, destFolder: URL(fileURLWithPath: "/tmp"),
                outputFiles: [], sizeBytes: nil, actualQuality: nil, attempt: 0, cooldownUntil: nil,
                playerClientUsed: client, playlistGroupID: nil, integrityVerdict: nil,
                availableActions: DownloadEngine.availableActions(for: state)
            ),
            queuePosition: nil
        )
    }

    private func group(speed: Double, eta: Int) -> PlaylistGroup {
        PlaylistGroup(
            id: id, title: "List", totalCount: 3, completedCount: 1, failedCount: 0,
            restartableCount: 0, runningCount: 2, cancellableCount: 2, rollupFraction: 0.5,
            speedBytesPerSec: speed, etaSeconds: eta, sizeBytes: nil, durationSeconds: nil,
            addedAt: start, finishedAt: nil, siteLabel: "—", typeLabel: "Video",
            qualityLabel: "—", destinationLabel: "tmp", clientUsedLabel: "—", attempt: 0,
            statusText: "Downloading", isCollapsed: false
        )
    }
}
