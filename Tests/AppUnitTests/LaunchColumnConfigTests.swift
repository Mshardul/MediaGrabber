@testable import GrabberKit
@testable import MediaGrabber
import XCTest

final class LaunchColumnConfigTests: XCTestCase {
    func test_reopenClearsSavedFiltersAndKeepsTheRest() {
        var loaded = ColumnConfig.default
        loaded.columnFilters = [.type: ["Video"]]
        loaded.sortColumn = .size
        loaded.sortDirection = .ascending
        loaded.setColumnWidth(.title, 320)
        loaded.setColumnVisible(.status, visible: true)

        let config = MediaGrabberApp.launchColumnConfig(resetState: false, loaded: loaded)

        XCTAssertTrue(config.columnFilters.isEmpty)
        XCTAssertEqual(config.columnOrder, loaded.columnOrder)
        XCTAssertEqual(config.visibleColumns, loaded.visibleColumns)
        XCTAssertEqual(config.sortColumn, .size)
        XCTAssertEqual(config.sortDirection, .ascending)
        XCTAssertEqual(config.columnWidths[.title], 320)
    }

    func test_resetStateStartsFromDefaultWithNoFilters() {
        var loaded = ColumnConfig.default
        loaded.columnFilters = [.type: ["Video"]]

        let config = MediaGrabberApp.launchColumnConfig(resetState: true, loaded: loaded)

        XCTAssertEqual(config, ColumnConfig.default)
    }
}
