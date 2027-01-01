import AppKit
@testable import GrabberKit
@testable import MediaGrabber
import XCTest

final class ColumnWidthTests: XCTestCase {
    func test_resolvedUsesOverride() {
        var config = ColumnConfig.default
        config.setColumnWidth(.title, 333)
        XCTAssertEqual(ColumnMetrics.resolvedWidth(for: .title, config: config), 333)
    }

    func test_resolvedFallsBackToDefault() {
        let config = ColumnConfig.default
        XCTAssertEqual(
            ColumnMetrics.resolvedWidth(for: .title, config: config),
            ColumnMetrics.width(for: .title)
        )
    }

    func test_clampEnforcesMinimum() {
        let min = ColumnMetrics.minWidth(for: .title)
        XCTAssertEqual(ColumnMetrics.clamped(10, for: .title), min)
    }

    func test_defaultColumnsFitActionsWithoutHorizontalScroll() {
        let columns = ColumnConfig.default.orderedVisibleColumns()
        let occupied = DownloadsGridColumns.selectionWidth
            + columns.reduce(CGFloat(0)) { $0 + ColumnMetrics.width(for: $1) }
        XCTAssertLessThanOrEqual(occupied, ColumnMetrics.tableViewport(windowWidth: 820))
        XCTAssertLessThanOrEqual(occupied, ColumnMetrics.tableViewport(windowWidth: 980))
    }

    @MainActor
    func test_roomyWidthsShowEveryDefaultHeadingWhole() {
        let font = DownloadsGridTokens.aurora.header
        for column in ColumnID.defaultVisible where ColumnMetrics.isResizable(column) && column != .title {
            let heading = ColumnMetrics.title(for: column).uppercased() as NSString
            let textWidth = heading.size(withAttributes: GridHeaderCell.titleAttributes(font: font)).width
            let roomy = ColumnMetrics.roomyWidth(for: column, headerFont: font)
            let icons: CGFloat = ColumnMetrics.supportsFilter(column) ? 2 : 1
            XCTAssertGreaterThanOrEqual(roomy - 24 - 14 * icons, textWidth, "\(column)")
        }
    }

    @MainActor
    func test_titleCueDiffersForFailedAndSaved() {
        let tokens = DownloadsGridTokens.aurora
        let failed = GridTitleCellView()
        failed.draw(titleContent(.failed(.unknown(raw: ""))), tokens: tokens)
        let saved = GridTitleCellView()
        saved.draw(titleContent(.completed), tokens: tokens)
        XCTAssertEqual(failed.cueIcon, .stateFailed)
        XCTAssertEqual(saved.cueIcon, .stateCompleted)
    }

    @MainActor
    func test_titleCellShowsThumbnailWithoutLosingStatusCue() {
        let tokens = DownloadsGridTokens.aurora
        let cell = GridTitleCellView()
        cell.draw(titleContent(.completed, showThumbnail: true), tokens: tokens)
        XCTAssertEqual(cell.cueIcon, .stateCompleted)
    }

    private func titleContent(_ state: JobState, showThumbnail: Bool = false) -> CellContent {
        .title(title: "Clip", state: state, thumbnailURL: nil, showThumbnail: showThumbnail, detail: "")
    }

    func test_thumbnailIsNotSortableOrResizable() {
        XCTAssertFalse(ColumnID.thumbnail.supportsSort)
        XCTAssertFalse(ColumnMetrics.isResizable(.thumbnail))
    }

    func test_actionsNotResizable() {
        XCTAssertFalse(ColumnMetrics.isResizable(.actions))
        XCTAssertTrue(ColumnMetrics.isResizable(.title))
    }

    func test_autoFitUsesWidestSampleAndMin() {
        let min = ColumnMetrics.minWidth(for: .site)
        let font = Theme(.aurora).nsFont(.body)
        let fitted = ColumnMetrics.autoFitWidth(
            sampleStrings: ["a", String(repeating: "W", count: 40)],
            min: min,
            font: font
        )
        XCTAssertGreaterThanOrEqual(fitted, min)
        let shortOnly = ColumnMetrics.autoFitWidth(sampleStrings: ["a"], min: min, font: font)
        XCTAssertEqual(shortOnly, min)
        XCTAssertGreaterThan(fitted, shortOnly)
    }

    func test_autoFitLeavesRoomForTheCellsIcons() {
        let font = Theme(.aurora).nsFont(.body)
        let text = String(repeating: "W", count: 20)
        let width = (text as NSString).size(withAttributes: [.font: font]).width
        for (column, thumbnail, around) in [
            (ColumnID.title, false, CGFloat(34)), (.title, true, 92), (.status, false, 42), (.site, false, 16)
        ] {
            let fitted = ColumnMetrics.autoFitWidth(
                sampleStrings: [text],
                min: 0,
                font: font,
                chrome: ColumnMetrics.cellChrome(for: column, showsThumbnail: thumbnail)
            )
            XCTAssertEqual(fitted, ceil(width) + around, "\(column)")
        }
    }
}
