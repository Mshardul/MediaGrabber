@testable import MediaGrabber
import XCTest

final class CountTextTests: XCTestCase {
    func test_countCapsAt99() {
        XCTAssertEqual(CountText.capped(0), "0")
        XCTAssertEqual(CountText.capped(99), "99")
        XCTAssertEqual(CountText.capped(100), "99+")
        XCTAssertEqual(CountText.capped(5000), "99+")
    }
}
