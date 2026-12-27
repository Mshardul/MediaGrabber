@testable import MediaGrabber
import XCTest

final class PinnedColumnsTests: XCTestCase {
    // A 1000pt table seen through 600pt, scrolled 100pt: checkbox, Title, one scrolling column, actions.
    private let visible = NSRect(x: 100, y: 0, width: 600, height: 400)

    private func offset(_ column: Int, originX: CGFloat, width: CGFloat) -> CGFloat {
        PinnedColumns.offset(
            for: column, of: 4, columnRect: NSRect(x: originX, y: 0, width: width, height: 0), visible: visible
        )
    }

    func test_outerColumnsFollowTheViewAndTheRestScroll() {
        XCTAssertEqual(offset(0, originX: 0, width: 32), 100)
        XCTAssertEqual(offset(1, originX: 32, width: 200), 100)
        XCTAssertEqual(offset(2, originX: 232, width: 608), 0)
        XCTAssertEqual(offset(3, originX: 840, width: 160), -300)
    }

    func test_aWideTitleLeavesRoomForTheScrollingColumns() {
        XCTAssertEqual(PinnedColumns.titleWidth(wanted: 900, viewport: 600, otherPinned: 192, minimum: 80), 328)
        XCTAssertEqual(PinnedColumns.titleWidth(wanted: 100, viewport: 200, otherPinned: 192, minimum: 80), 80)
    }
}
