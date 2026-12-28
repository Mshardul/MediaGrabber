@testable import MediaGrabber
import XCTest

final class DialogWidthTests: XCTestCase {
    func test_widthFollowsTheWindowLayout() {
        let expected: [(CGFloat, CGFloat)] = [(820, 420), (959, 420), (960, 460), (1439, 460), (1440, 520)]
        for (window, card) in expected {
            XCTAssertEqual(DialogWidth.points(forWindowWidth: window), card, "window \(window)")
        }
    }
}
