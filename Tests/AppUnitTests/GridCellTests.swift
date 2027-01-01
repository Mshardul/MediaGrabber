import AppKit
@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class GridCellTests: XCTestCase {
    private let id = UUID()
    private let tokens = DownloadsGridTokens.aurora

    func test_showingTheSameContentTwiceDoesNotRedraw() {
        let cell = CountingCell()

        cell.show(.text("a", toolTip: nil), appearance: appearance(.auroraMintIris), tokens: tokens)
        cell.show(.text("a", toolTip: nil), appearance: appearance(.auroraMintIris), tokens: tokens)

        XCTAssertEqual(cell.draws, 1)
    }

    func test_newAppearanceRedrawsUnchangedContent() {
        let cell = CountingCell()

        cell.show(.text("a", toolTip: nil), appearance: appearance(.auroraMintIris), tokens: tokens)
        cell.show(.text("a", toolTip: nil), appearance: appearance(.auroraLimeForest), tokens: tokens)

        XCTAssertEqual(cell.draws, 2)
    }

    func test_actionButtonSendsItsJobID() throws {
        let cell = GridActionsCellView(frame: NSRect(x: 0, y: 0, width: 200, height: 40))
        var sent: [GridIntent] = []
        cell.send = { sent.append($0) }
        cell.show(.actions(jobID: id, available: [.pause]), appearance: appearance(.auroraMintIris), tokens: tokens)

        try XCTUnwrap(buttons(in: cell).first { $0.accessibilityLabel() == "Pause" }).performClick(nil)

        XCTAssertEqual(sent, [.row(id, .pause)])
    }

    func test_disclosureSendsItsGroupID() {
        let button = GridDisclosureButton(frame: NSRect(x: 0, y: 0, width: 20, height: 20))
        var sent: [GridIntent] = []
        button.send = { sent.append($0) }
        button.show(
            .disclosure(groupID: id, title: "List", collapsed: false),
            appearance: appearance(.auroraMintIris),
            tokens: tokens
        )

        button.performClick(nil)

        XCTAssertEqual(sent, [.setCollapsed(id, true)])
    }

    private func appearance(_ palette: PaletteKind) -> CellAppearance {
        CellAppearance(kind: .aurora, palette: MediaGrabber.palette(for: palette))
    }

    private func buttons(in view: NSView) -> [NSButton] {
        view.subviews.flatMap { ($0 as? NSButton).map { [$0] } ?? buttons(in: $0) }
    }
}

private final class CountingCell: NSView, GridCell {
    var shown: (content: CellContent, appearance: CellAppearance)?
    var send: ((GridIntent) -> Void)?
    private(set) var draws = 0

    func draw(_: CellContent, tokens _: DownloadsGridTokens) {
        draws += 1
    }
}
