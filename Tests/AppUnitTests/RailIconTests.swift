@testable import MediaGrabber
import XCTest

final class RailIconTests: XCTestCase {
    func test_everyRailRow_hasItsIcon() {
        XCTAssertEqual(FilterChip.allCases.map(\.icon), [.railAll, .railDownloading, .railDone, .railInactive])
        XCTAssertEqual(PreferencesPane.allCases.map(\.icon), [
            .folder, .picture, .connection, .signIn, .restart,
            .log, .lock, .log, .tools, .pulse
        ])
        XCTAssertEqual(AboutTab.allCases.map(\.icon), [.info, .person])
    }
}
