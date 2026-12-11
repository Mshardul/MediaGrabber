@testable import MediaGrabber
import SwiftUI
import XCTest

final class SVGPathDataTests: XCTestCase {
    func test_absoluteAndRelativeLines_endAtTheSamePlace() throws {
        let absolute = try SVGPathData.parse("M2 3L12 3L12 13z")
        let relative = try SVGPathData.parse("m2 3l10 0l0 10z")
        XCTAssertEqual(absolute.boundingRect, CGRect(x: 2, y: 3, width: 10, height: 10))
        XCTAssertEqual(relative.boundingRect, absolute.boundingRect)
    }

    func test_horizontalAndVerticalMoves_followTheCurrentPoint() throws {
        let path = try SVGPathData.parse("M4 4H10V12h-6v-8z")
        XCTAssertEqual(path.boundingRect, CGRect(x: 4, y: 4, width: 6, height: 8))
    }

    func test_numbersPackedWithoutSpaces_areRead() throws {
        let path = try SVGPathData.parse("M10 10h-5-5v.5.5")
        XCTAssertEqual(path.boundingRect.minX, 0, accuracy: 0.001)
        XCTAssertEqual(path.boundingRect.maxY, 11, accuracy: 0.001)
    }

    func test_extraPairsAfterMove_drawLines() throws {
        let path = try SVGPathData.parse("M0 0 8 0 8 6")
        XCTAssertEqual(path.boundingRect, CGRect(x: 0, y: 0, width: 8, height: 6))
    }

    func test_semicircleArc_reachesTheTopOfItsCircle() throws {
        let path = try SVGPathData.parse("M2 12a10 10 0 0 1 20 0")
        let box = path.boundingRect
        XCTAssertEqual(box.minX, 2, accuracy: 0.01)
        XCTAssertEqual(box.maxX, 22, accuracy: 0.01)
        XCTAssertEqual(box.minY, 2, accuracy: 0.01)
        XCTAssertEqual(box.maxY, 12, accuracy: 0.01)
    }

    func test_sweepFlag_choosesWhichSideTheArcBulges() throws {
        let above = try SVGPathData.parse("M2 12a10 10 0 0 1 20 0")
        let below = try SVGPathData.parse("M2 12a10 10 0 0 0 20 0")
        XCTAssertLessThan(above.boundingRect.minY, 12)
        XCTAssertGreaterThan(below.boundingRect.maxY, 12)
    }

    func test_fullCircleFromTwoArcs_fillsItsSquare() throws {
        let path = try SVGPathData.parse("M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18z")
        let box = path.boundingRect
        XCTAssertEqual(box.minX, 3, accuracy: 0.01)
        XCTAssertEqual(box.maxX, 21, accuracy: 0.01)
        XCTAssertEqual(box.minY, 3, accuracy: 0.01)
        XCTAssertEqual(box.maxY, 21, accuracy: 0.01)
    }

    func test_tooSmallRadius_isScaledUpToReachTheEnd() throws {
        let path = try SVGPathData.parse("M0 0a1 1 0 0 1 10 0")
        XCTAssertEqual(path.boundingRect.maxX, 10, accuracy: 0.01)
    }

    func test_cubicCurve_endsAtItsEndPoint() throws {
        let path = try SVGPathData.parse("M0 0c0 5 5 10 10 10")
        XCTAssertEqual(try XCTUnwrap(path.currentPoint).x, 10, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(path.currentPoint).y, 10, accuracy: 0.001)
    }

    func test_unknownCommand_isRejected() {
        XCTAssertThrowsError(try SVGPathData.parse("M0 0Q5 5 10 0"))
    }

    func test_missingNumber_isRejected() {
        XCTAssertThrowsError(try SVGPathData.parse("M0 0L5"))
    }

    func test_numbersBeforeAnyCommand_areRejected() {
        XCTAssertThrowsError(try SVGPathData.parse("5 5 10 10"))
    }

    func test_numbersAfterClose_areRejected() {
        XCTAssertThrowsError(try SVGPathData.parse("M0 0L5 5z 3 3"))
    }
}
