@testable import MediaGrabber
import XCTest

final class UpdateRowTests: XCTestCase {
    func test_noNewerVersion_offersACheck() {
        XCTAssertEqual(
            UpdateRow.make(current: "1.0.0", found: nil),
            UpdateRow(versionText: "1.0.0", buttonTitle: "Check", hasUpdate: false)
        )
    }

    func test_newerVersion_showsTheChangeAndOffersTheUpdate() {
        XCTAssertEqual(
            UpdateRow.make(current: "1.0.0", found: "1.4"),
            UpdateRow(versionText: "1.0.0 \u{2192} 1.4", buttonTitle: "Update", hasUpdate: true)
        )
    }
}
