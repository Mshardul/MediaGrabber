@testable import GrabberKit
import XCTest

final class LogEventToolsTests: XCTestCase {
    func testToolsEventNamesTheDownloaderVersionAndPath() {
        let event = LogEvent.toolsResolved(
            ytDlpVersion: "2026.11.23",
            ytDlpPath: "/Applications/MediaGrabber.app/yt-dlp"
        )
        XCTAssertEqual(event.key, "app.tools")
        XCTAssertEqual(event.fields["yt_dlp_version"], "2026.11.23")
        XCTAssertEqual(event.fields["yt_dlp_path"], "/Applications/MediaGrabber.app/yt-dlp")
    }

    func testAttemptEventsCarryTheClientAndTheOutcome() {
        let probe = LogEvent.probeAttempt(
            url: "https://youtu.be/x",
            attempt: 2,
            client: "tv_simply",
            outcome: "ok",
            retrying: false
        )
        XCTAssertEqual(probe.key, "probe.attempt")
        XCTAssertEqual(probe.fields["client"], "tv_simply")
        XCTAssertEqual(probe.fields["attempt"], "2")
        let none = LogEvent.probeAttempt(
            url: "https://vimeo.com/1",
            attempt: 1,
            client: nil,
            outcome: "botCheck",
            retrying: false
        )
        XCTAssertEqual(none.fields["client"], "-")
    }
}
