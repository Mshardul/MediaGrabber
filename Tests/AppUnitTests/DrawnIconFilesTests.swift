import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class DrawnIconFilesTests: XCTestCase {
    private let sourceFolder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Resources/Icons")

    func test_everyIconName_hasAFileInEveryTheme_andNoFileIsLeftOver() throws {
        let expected = Set(DrawnIconName.allCases.map { "\($0.rawValue).svg" })
        for theme in ThemeKind.allCases {
            let folder = sourceFolder.appendingPathComponent(theme.iconFolder)
            let found = try Set(FileManager.default.contentsOfDirectory(atPath: folder.path))
            XCTAssertEqual(found, expected, theme.iconFolder)
        }
    }

    func test_everyIconFile_parsesIntoShapes() throws {
        for theme in ThemeKind.allCases {
            for name in DrawnIconName.allCases {
                let url = sourceFolder.appendingPathComponent("\(theme.iconFolder)/\(name.rawValue).svg")
                let drawing = try IconFileParser.parse(Data(contentsOf: url))
                XCTAssertFalse(drawing.layers.isEmpty, url.lastPathComponent)
            }
        }
    }

    func test_everyIcon_isBundledInTheApp() {
        for theme in ThemeKind.allCases {
            for name in DrawnIconName.allCases {
                XCTAssertNotNil(IconLibrary.drawing(name, theme: theme), "\(theme.iconFolder)/\(name.rawValue)")
            }
        }
    }

    func test_fileWithAnotherElement_isRejected() {
        let svg = #"<svg viewBox="0 0 24 24"><circle class="td-a" d="M0 0"/></svg>"#
        XCTAssertThrowsError(try IconFileParser.parse(Data(svg.utf8)))
    }

    func test_fileWithAnotherViewBox_isRejected() {
        let svg = #"<svg viewBox="0 0 16 16"><path class="td-a" d="M0 0L4 4z"/></svg>"#
        XCTAssertThrowsError(try IconFileParser.parse(Data(svg.utf8)))
    }

    func test_fileWithNoShapes_isRejected() {
        XCTAssertThrowsError(try IconFileParser.parse(Data(#"<svg viewBox="0 0 24 24"></svg>"#.utf8)))
    }

    func test_rowActionKinds_mapToTheLockedHomeSet() {
        let drawn = RowAction.allCases.compactMap(\.iconKind.drawnName)
        XCTAssertEqual(drawn.count, RowAction.allCases.count)
        XCTAssertEqual(IconKind.cancel.drawnName, .stop)
        XCTAssertEqual(IconKind.retryWithCookies.drawnName, .signIn)
    }
}
