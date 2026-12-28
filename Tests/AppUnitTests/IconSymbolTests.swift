@testable import MediaGrabber
import XCTest

final class IconSymbolTests: XCTestCase {
    @MainActor
    func test_everyIconHasASymbolOrADrawing() {
        for theme in [Theme(.aurora), Theme(.tapeDeck)] {
            for kind in IconKind.allCases {
                let drawn = kind.drawnName.flatMap { IconLibrary.drawing($0, theme: theme.kind) }
                XCTAssertTrue(drawn != nil || kind.nsImage(pointSize: 12) != nil, "\(theme.kind) \(kind)")
            }
        }
    }
}
