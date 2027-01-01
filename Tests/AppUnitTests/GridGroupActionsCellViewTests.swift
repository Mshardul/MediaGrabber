import AppKit
@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class GridGroupActionsCellViewTests: XCTestCase {
    private let groupID = UUID()

    // Which header buttons can be pressed for a playlist holding these videos.
    private func enabled(_ states: [JobState]) throws -> [String] {
        let store = RowStore()
        store.applyGroups([PersistedPlaylistGroup(
            id: groupID, title: "Road Trip", sourceURL: "https://example.com/playlist", isCollapsed: false
        )])
        store.apply(.snapshot(QueueSnapshot(
            jobs: states.map { AppModelTestHelpers.jobSnapshot(state: $0, playlistGroupID: groupID) },
            revision: 1, queueHalt: nil, hostRateSummary: [:], isOnline: true
        )))
        let cell = GridGroupActionsCellView(frame: .zero)
        let content = try GridCellPresenter.content(
            for: .header(XCTUnwrap(store.groups.first)),
            column: .data(.actions),
            context: PresentationContext(selectedJobIDs: [], showThumbnail: false, now: .now)
        )
        cell.draw(content, tokens: .aurora)
        return buttons(in: cell).filter(\.isEnabled).map(\.title)
    }

    private func buttons(in view: NSView) -> [NSButton] {
        view.subviews.flatMap { ($0 as? NSButton).map { [$0] } ?? buttons(in: $0) }
    }

    func test_headerButtonsFollowWhatTheVideosAllow() throws {
        XCTAssertEqual(try enabled([.running]), ["Pause all", "Cancel all"])
        XCTAssertEqual(try enabled([.queued]), ["Cancel all"])
        XCTAssertEqual(try enabled([.cancelled]), ["Restart failed"])
        XCTAssertEqual(try enabled([.failed(.unavailable)]), ["Restart failed"])
        XCTAssertEqual(try enabled([.completed]), [])
    }
}
