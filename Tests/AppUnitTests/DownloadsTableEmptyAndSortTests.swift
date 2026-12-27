@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
extension DownloadsTableTests {
    func test_filteredEmptyShowsCorrectLine() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([snap(1, state: .completed)])))
        // Use column filter to trigger filtered empty state
        var config = ColumnConfig.default
        config.columnFilters = [.status: ["completed"]]
        store.setColumnConfig(config)

        let info = TablePresentation.emptyStateInfo(
            rowCount: store.rows.count,
            visibleCount: store.visibleItems.count,
            activeChip: store.activeChip,
            columnFilters: config.columnFilters
        )
        XCTAssertNotNil(info)
        XCTAssertEqual(info?.heading, "No downloads match")
        XCTAssertEqual(info?.message, "Your column filters hide every download here.")
        XCTAssertEqual(info?.buttonTitle, "Clear filters")
        XCTAssertEqual(info?.action, .clearFilters)
        XCTAssertEqual(info?.mood, .clouded)
        XCTAssertTrue(info?.showsHeadings == true)
    }

    func test_emptyQueueShowsCorrectLine() {
        let store = RowStore()
        let info = TablePresentation.emptyStateInfo(
            rowCount: store.rows.count,
            visibleCount: store.visibleItems.count,
            activeChip: .all,
            columnFilters: [:]
        )
        XCTAssertNotNil(info)
        XCTAssertEqual(info?.heading, "No downloads yet")
        XCTAssertEqual(info?.message, "Everything you grab is listed here.")
        XCTAssertEqual(info?.buttonTitle, "Grab a link")
        XCTAssertEqual(info?.action, .grabLink)
        XCTAssertEqual(info?.mood, .waiting)
        XCTAssertFalse(info?.showsHeadings == true)
    }

    func test_emptyDownloadingViewShowsRestingMood() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([snap(1, state: .completed)])))
        store.activeChip = .downloading

        let info = TablePresentation.emptyStateInfo(
            rowCount: store.rows.count,
            visibleCount: store.visibleItems.count,
            activeChip: store.activeChip,
            columnFilters: [:]
        )
        XCTAssertNotNil(info)
        XCTAssertEqual(info?.heading, "Nothing is downloading")
        XCTAssertEqual(info?.message, "Downloads in progress show up here.")
        XCTAssertEqual(info?.buttonTitle, "Grab a link")
        XCTAssertEqual(info?.action, .grabLink)
        XCTAssertEqual(info?.mood, .resting)
        XCTAssertFalse(info?.showsHeadings == true)
    }

    func test_emptyDoneViewShowsRestingMood() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([snap(1, state: .cancelled)])))
        store.activeChip = .done

        let info = TablePresentation.emptyStateInfo(
            rowCount: store.rows.count,
            visibleCount: store.visibleItems.count,
            activeChip: store.activeChip,
            columnFilters: [:]
        )
        XCTAssertNotNil(info)
        XCTAssertEqual(info?.heading, "Nothing saved yet")
        XCTAssertEqual(info?.message, "Finished downloads show up here.")
        XCTAssertEqual(info?.mood, .resting)
    }

    func test_emptyInactiveViewShowsRestingMood() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([snap(1, state: .running)])))
        store.activeChip = .inactive

        let info = TablePresentation.emptyStateInfo(
            rowCount: store.rows.count,
            visibleCount: store.visibleItems.count,
            activeChip: store.activeChip,
            columnFilters: [:]
        )
        XCTAssertNotNil(info)
        XCTAssertEqual(info?.heading, "Nothing needs attention")
        XCTAssertEqual(info?.message, "Failed and cancelled downloads show up here.")
        XCTAssertEqual(info?.mood, .resting)
    }

    func test_clearFilters_resetsChipAndColumnFilters() {
        let store = RowStore()
        store.apply(.snapshot(queueSnapshot([snap(1, state: .completed)])))
        store.activeChip = .downloading
        var config = ColumnConfig.default
        config.columnFilters = [.status: ["completed"]]
        store.setColumnConfig(config)
        XCTAssertTrue(store.visibleItems.isEmpty)

        store.clearFilters(updating: &config)

        XCTAssertEqual(store.activeChip, .all)
        XCTAssertTrue(config.columnFilters.isEmpty)
        XCTAssertEqual(store.visibleItems.count, 1)
    }

    func qualityKey(kind: DownloadKind, actual: String? = nil) -> Double? {
        let row = RowModel(snap(1, state: .completed, kind: kind, actualQuality: actual), queuePosition: nil)
        return RowStore().sortKey(row, column: .quality)
    }

    func test_qualityColumnSortsByResolution() throws {
        let low = try XCTUnwrap(qualityKey(kind: .video(maxHeight: 480), actual: "480p"))
        let mid = try XCTUnwrap(qualityKey(kind: .video(maxHeight: 1080), actual: "1080p"))
        let high = try XCTUnwrap(qualityKey(kind: .video(maxHeight: Int.max), actual: "2160p"))
        XCTAssertEqual(low, 480)
        XCTAssertLessThan(low, mid)
        XCTAssertLessThan(mid, high)
    }

    func test_qualityColumnSortsByDownloadedResolution() throws {
        let key = try XCTUnwrap(qualityKey(kind: .video(maxHeight: 1080), actual: "720p"))
        XCTAssertEqual(key, 720)
    }

    func test_qualityColumnSortsAudioFormats() throws {
        let m4a = try XCTUnwrap(qualityKey(kind: .audio(format: .m4a)))
        let mp3 = try XCTUnwrap(qualityKey(kind: .audio(format: .mp3)))
        XCTAssertLessThan(m4a, mp3)
    }

    func test_qualityColumnWithoutKnownQualityHasNoSortKey() {
        XCTAssertNil(qualityKey(kind: .video(maxHeight: 1080)))
        XCTAssertNil(qualityKey(kind: .video(maxHeight: Int.max)))
    }
}
