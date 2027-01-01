@testable import GrabberKit
@testable import MediaGrabber
import XCTest

final class PlaylistSavedSummaryTests: XCTestCase {
    private let id = UUID()

    private func group(completed: Int, failed: Int = 0, unfinished: Int = 0, total: Int = 3) -> PlaylistGroupSnapshot {
        PlaylistGroupSnapshot(
            id: id, title: "Mix", sourceURL: "https://example.com/list", isCollapsed: false,
            totalCount: total, completedCount: completed, failedCount: failed,
            runningCount: 0, cancellableCount: unfinished, rollupFraction: 0
        )
    }

    private func finished(_ previous: PlaylistGroupSnapshot?, _ current: PlaylistGroupSnapshot) -> [UUID] {
        PlaylistSavedSummary.finished(previous: previous.map { [$0] } ?? [], current: [current]).map(\.id)
    }

    func test_groupThatSavesItsLastVideoIsReturnedOnce() {
        XCTAssertEqual(finished(group(completed: 2), group(completed: 3)), [id])
        XCTAssertEqual(finished(group(completed: 3), group(completed: 3)), [])
    }

    func test_groupWithFailuresIsNotReturned() {
        XCTAssertEqual(finished(group(completed: 1), group(completed: 2, failed: 1)), [])
    }

    func test_groupWithACancelledVideoIsReturnedWhenTheRestAreSaved() {
        XCTAssertEqual(finished(group(completed: 1, unfinished: 1), group(completed: 2)), [id])
    }

    func test_groupWithUnfinishedVideosIsNotReturned() {
        XCTAssertEqual(finished(group(completed: 1, unfinished: 2), group(completed: 2, unfinished: 1)), [])
    }

    func test_cancellingTheLastUnfinishedVideoIsNotAFinish() {
        XCTAssertEqual(finished(group(completed: 2, unfinished: 1), group(completed: 2)), [])
    }

    func test_summaryWaitsForAVideoThatNeedsAName() {
        let held = PlaylistSavedSummary.finished(
            previous: [group(completed: 1, unfinished: 1)], current: [group(completed: 2)], waiting: [id]
        )
        let answered = PlaylistSavedSummary.finished(
            previous: [group(completed: 2)], current: [group(completed: 2)], wasWaiting: [id]
        )

        XCTAssertTrue(held.isEmpty)
        XCTAssertEqual(answered.map(\.id), [id])
    }

    func test_groupAbsentBeforeIsNotReturned() {
        XCTAssertEqual(finished(nil, group(completed: 3)), [])
    }

    func test_removingTheUnfinishedVideoIsNotAFinish() {
        XCTAssertEqual(finished(group(completed: 2, failed: 1), group(completed: 2, total: 2)), [])
    }
}
