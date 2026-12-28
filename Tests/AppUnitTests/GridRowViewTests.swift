import AppKit
@testable import MediaGrabber
import XCTest

@MainActor
final class GridRowViewTests: XCTestCase {
    func test_reusedRowForgetsHoverAndPress() throws {
        let row = GridRowView()
        let enter = try XCTUnwrap(NSEvent.enterExitEvent(
            with: .mouseEntered, location: .zero, modifierFlags: [], timestamp: 0,
            windowNumber: 0, context: nil, eventNumber: 0, trackingNumber: 0, userData: nil
        ))
        row.mouseEntered(with: enter)
        row.isPressed = true
        XCTAssertTrue(row.isHovered)

        row.prepareForReuse()

        XCTAssertFalse(row.isHovered)
        XCTAssertFalse(row.isPressed)
    }
}
