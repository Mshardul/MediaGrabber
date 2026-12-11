@testable import MediaGrabber
import XCTest

final class IconLayerStyleTests: XCTestCase {
    func test_auroraLine_isAPrimaryStroke() throws {
        let style = try IconLayerStyle(classes: "au-line")
        XCTAssertEqual(style.stroke, IconPaint(tone: .primary))
        XCTAssertNil(style.fill)
        XCTAssertEqual(style.strokeWidth, 1.75)
    }

    func test_auroraFill_isAPrimaryStrokeWithAFaintTint() throws {
        let style = try IconLayerStyle(classes: "au-fill")
        XCTAssertEqual(style.stroke, IconPaint(tone: .primary))
        XCTAssertEqual(style.fill, IconPaint(tone: .primary, opacity: 0.18))
    }

    func test_auroraDetail_isASecondaryStroke() throws {
        XCTAssertEqual(try IconLayerStyle(classes: "au-detail").stroke, IconPaint(tone: .secondary))
    }

    func test_auroraDots_areSolid() throws {
        XCTAssertEqual(try IconLayerStyle(classes: "au-dot").fill, IconPaint(tone: .primary))
        XCTAssertEqual(try IconLayerStyle(classes: "au-dot-b").fill, IconPaint(tone: .secondary))
    }

    func test_bold_thickensTheStrokeInEitherOrder() throws {
        XCTAssertEqual(try IconLayerStyle(classes: "au-fill au-bold").strokeWidth, 2.2)
        XCTAssertEqual(try IconLayerStyle(classes: "au-bold au-line").strokeWidth, 2.2)
    }

    func test_tapeDeckShapes_areFlatFillsInTheirRole() throws {
        XCTAssertEqual(try IconLayerStyle(classes: "td-a").fill, IconPaint(tone: .primary))
        XCTAssertEqual(try IconLayerStyle(classes: "td-b").fill, IconPaint(tone: .secondary))
        XCTAssertEqual(try IconLayerStyle(classes: "td-p").fill, IconPaint(tone: .paper))
        XCTAssertNil(try IconLayerStyle(classes: "td-a").stroke)
    }

    func test_tapeDeckStrokes_areThickPrints() throws {
        XCTAssertEqual(try IconLayerStyle(classes: "td-sa").strokeWidth, 3)
        XCTAssertEqual(try IconLayerStyle(classes: "td-sb").stroke, IconPaint(tone: .secondary))
        XCTAssertEqual(try IconLayerStyle(classes: "td-sp").stroke, IconPaint(tone: .paper))
        XCTAssertEqual(try IconLayerStyle(classes: "td-sp").strokeWidth, 2.4)
    }

    func test_evenOdd_cutsHolesOutOfAFill() throws {
        XCTAssertTrue(try IconLayerStyle(classes: "td-a td-eo").evenOdd)
        XCTAssertFalse(try IconLayerStyle(classes: "td-a").evenOdd)
    }

    func test_unknownClass_isRejected() {
        XCTAssertThrowsError(try IconLayerStyle(classes: "td-a glow"))
    }

    func test_classThatDrawsNothing_isRejected() {
        XCTAssertThrowsError(try IconLayerStyle(classes: "au-bold"))
        XCTAssertThrowsError(try IconLayerStyle(classes: "td-eo"))
    }
}
