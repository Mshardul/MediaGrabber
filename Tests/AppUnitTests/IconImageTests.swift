import AppKit
@testable import MediaGrabber
import XCTest

@MainActor
final class IconImageTests: XCTestCase {
    func test_imageLeavesRoomForGlow_andAlignsOnTheIconSquare() throws {
        let image = try XCTUnwrap(IconImage.make(.filter, theme: Theme(.aurora), size: .extraSmall))
        let side = IconSize.extraSmall.rawValue

        XCTAssertEqual(image.alignmentRect.size, NSSize(width: side, height: side))
        XCTAssertGreaterThan(image.size.width, side)
        XCTAssertEqual(image.alignmentRect.midX, image.size.width / 2)
        XCTAssertEqual(image.alignmentRect.midY, image.size.height / 2)
    }

    func test_glowFadesOutBeforeTheImageEdge() throws {
        let image = try XCTUnwrap(IconImage.make(.filter, theme: Theme(.aurora), size: .mark))
        let bitmap = try NSBitmapImageRep(data: XCTUnwrap(image.tiffRepresentation))
        let rep = try XCTUnwrap(bitmap)
        let border = (0 ..< rep.pixelsWide).flatMap { [($0, 0), ($0, rep.pixelsHigh - 1)] }
            + (0 ..< rep.pixelsHigh).flatMap { [(0, $0), (rep.pixelsWide - 1, $0)] }

        for (column, row) in border {
            XCTAssertLessThan(rep.colorAt(x: column, y: row)?.alphaComponent ?? 1, 0.02, "\(column),\(row)")
        }
    }

    func test_rowActionButtonsKeepTheirSize() throws {
        let cell = GridActionsCellView(frame: NSRect(x: 0, y: 0, width: 200, height: 40))
        cell.draw(.actions(jobID: UUID(), available: [.pause, .remove]), tokens: GridHeaderCell.sharedTokens)
        cell.layoutSubtreeIfNeeded()

        let stack = try XCTUnwrap(cell.subviews.first as? NSStackView)
        let shown = stack.arrangedSubviews.filter { !$0.isHidden }

        XCTAssertEqual(shown.map(\.frame.size), Array(repeating: NSSize(width: 27, height: 27), count: 2))
    }
}
